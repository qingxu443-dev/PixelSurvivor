# Crimson Circulation — Implementation Specification

Status: implemented on `dev/1.0`; automated regression coverage is active. Balance tuning and Android device acceptance remain pending.
Target branch: `dev/1.0`
Design source: Notion 1.0 plan, section 8.13.
Challenge ID: `crimson_circulation`
Required hero: `semmelweis`
Fixed duration: 300 seconds.
Rules version: initial challenge-specific version 1 (use the project's run rules version mechanism; do not silently alter the global version for this challenge).

## 1. Non-negotiable product rules

1. Semmelweis is locked in every normal mode and every other challenge until this challenge is won.
2. The challenge is the only entry that grants a temporary trial authorization for Semmelweis.
3. The challenge always forces Semmelweis and its dedicated arena/map.
4. Victory requires killing Pulseless Core before the 300-second timer expires while the player is alive.
5. First victory permanently unlocks Semmelweis. Normal difficulty is sufficient; no rating, node-completion, or optional condition is required.
6. Failure, timeout, death, voluntary exit, crash, and save-write failure must never grant the unlock.
7. All three challenge-only branches, the retained bolt branch, node effects, environmental effects and temporary permissions are run-local and must be cleaned up on exit/retry/mode switch.
8. Work remains on `dev/1.0`; do not merge to `main`, create release packages, or claim Android acceptance without evidence.

## 2. Existing architecture to reuse

The current branch already has these patterns:
- `core/mode_registry.gd`: declarative challenge metadata, forced hero/map, timer, HUD type, pool ID, ratings and reward IDs.
- `core/run_config.gd`: run identity, mode/challenge/hero/map/difficulty/seed and rules version.
- `data/challenge_skills.gd`: challenge-only upgrade pools, evolution definitions, `POOLS`, and `POOL_HERO` guards.
- `challenges/flame_calamity_runner.gd`: isolated `RefCounted` runner with `setup(host)`, `update(delta)`, `clear()`, host callbacks, world entities represented through the shared enemy/hit pipeline.
- `challenges/flame_branch_runtime.gd`: challenge-only branch effects gated by exact mode + challenge + hero.
- `systems/save_manager.gd`: profile schema v2, `unlocks.heroes`, additive defaults/migration and verified backup/rollback writes.
- `systems/record_store.gd`: challenge records, reward ledger and idempotent first-clear rewards.
- `tests/challenge_content_regression.gd`, `challenge_flow_regression.gd`, `challenge_matrix_regression.gd`, `semmelweis_regression.gd`: existing test conventions.

Do not assume all runner hook names from Flame Calamity are suitable. During implementation, inspect the current `main.gd` call sites and use the smallest shared host interface possible. Keep challenge logic out of the already-large `main.gd` wherever the existing runner pattern permits.

## 3. Registry and data contract

Add a challenge entry to `ModeRegistry.CHALLENGES`:
- `available: true`
- `name: 猩红循环`
- `desc: 塞梅尔维斯专属五分钟角色解锁试炼。`
- `objective: 300 秒内击败无脉之核。`
- `failure: 玩家死亡或倒计时结束时 Boss 仍存活。`
- `time: 300.0`
- `boss_at: 240.0` (elapsed seconds; equivalent to 01:00 remaining)
- `hero_id: semmelweis`
- `map_id: crimson_clinic`
- `map_fixed: true`
- `hud: crimson`
- `pool: crimson_circulation`
- reward IDs must be unique and valid under the existing reward framework. Add an explicit character-unlock reward event/target rather than pretending the character unlock is only a badge/title.

Add `crimson_clinic` to the map registry only if the current map validation requires every fixed map ID to exist there. The challenge runner owns the encounter layout; do not create a parallel map-selection flow. Verify that fixed-map challenges skip map selection using the shared setup path.

Add `CRIMSON_CIRCULATION` to `data/challenge_skills.gd`, register it in `POOLS`, and add `"crimson_circulation": "semmelweis"` to `POOL_HERO`. The pool must not load unless mode, challenge and hero all match.

## 4. Timer and encounter timeline

Use elapsed challenge time in seconds (0 to 300); display remaining time as 05:00 down to 00:00.

| Elapsed | Remaining | Stage | Runtime action |
|---:|---:|---|---|
| 0–70 | 05:00–03:50 | Reclaim the Circuit | Spawn initial enemy pressure; teach blood collection; all three nodes begin dormant. |
| 70–150 | 03:50–02:30 | Restore the Circuit | Add node-hunter pressure; enemies may target active nodes; two active nodes enable capped blood return. |
| 150–240 | 02:30–01:00 | Crimson Contamination | Start telegraphed contamination cycles; domain pulses can cleanse affected ground. |
| 240–300 | 01:00–00:00 | Pulseless Core | Spawn the boss exactly once; maintain controlled adds; boss defeat before deadline wins. |

- Timer starts only after the run is initialized and player input is enabled.
- Upgrade selection and pause freeze simulation and timer together. No wall-clock/offline timer.
- Stage transitions are based on elapsed time and must be idempotent (one event per threshold).
- At elapsed 300.0, use the existing same-frame outcome arbitration. Preserve the project's established priority (player death/critical failure before timeout before victory); a boss kill that is processed after timeout cannot grant victory.
- Boss spawns at 240 seconds even if all nodes are dormant. Node completion is never a hard gate.

## 5. Arena and node system

### Arena

Use a fixed top-down arena on the existing map-size coordinate system. Three nodes are placed at deterministic positions relative to map bounds, not random positions:
- Heart: approximately (50%, 28%).
- Left vessel: approximately (25%, 65%).
- Right vessel: approximately (75%, 65%).

Clamp positions to safe margins and validate minimum separation from spawn/player positions. The node graph is visual only; connection lines do not block movement. Use the existing collision/map boundary rules. No new navigation mesh or tilemap is required for the first playable implementation.

### Node state

Each node stores:
`id`, `position`, `active`, `integrity`, `max_integrity`, `interaction_progress`, `disabled_until`, `activation_count`.

Initial values:
- Dormant; integrity 3/3; no effect.
- First activation costs 20 blood and requires a 0.75-second uninterrupted interaction while within 58 px.
- Re-activation after destruction costs 15 blood and requires the same interaction.
- Interaction cancels if player leaves range, takes damage, dies, or blood becomes insufficient. Do not deduct blood until interaction completes.
- Enemies can damage active nodes only; each completed node attack removes 1 integrity. At 0 integrity, node becomes disabled for 8 seconds, then returns dormant with 3 integrity. It is not permanently destroyed.
- One enemy attack can damage only one node; add a per-enemy attack cooldown of at least 1.5 seconds to prevent multi-hit loops.
- Node attacks must be telegraphed and use the shared enemy update/target logic where practical. Do not make every ordinary enemy ignore the player and path to nodes.
- Node effects stop immediately when disabled and resume on reactivation.

### Node effects

| Node | Effect while active |
|---|---|
| Heart | Blood gained from valid sources +15%, rounded down per event, with minimum 1 only when base gain is positive. |
| Left vessel | Blood Domain duration +1.0 second; still obeys existing 11-second cap. |
| Right vessel | Blood Rune radius +15%; still obeys existing rune cap and spawn guard. |

- With two or more active nodes, return 2 blood every 10 seconds; total return per run capped at 20. No return when domain is active if the existing Semmelweis rules pause blood gain.
- All three active at once grants one boss-only benefit: first Reverse Circulation cast has +1 second telegraph and 15% less shield. This is consumed once, not a permanent global buff.
- Nodes are optional objectives. Player can win with zero active nodes; nodes only improve efficiency and boss fight options.

## 6. Blood economy and Semmelweis integration

Reuse the existing Semmelweis 0–100 blood pool and current gain rules; do not create a second challenge meter.
- Existing base gain references: +2 per valid bolt hit (per-target 0.8 s window), +2 ordinary kill, +8 elite, +15 boss, exclusive kill tiers. Keep current implementation authoritative.
- Node activation costs 20/15 blood; domain continues to cost 100 blood and 1 HP under current safety checks.
- Blood is never awarded by healing, shields, node interaction itself, domain pulses, runes or environmental cleanup.
- Node heart multiplier is challenge-local and applies only after validating the source; no rounding exploit and no multiplier to scripted refunds.
- Prevent recursive rune/domain/chain damage from creating blood unless the existing hit source is explicitly a valid blood source (default false).
- Never route domain sacrifice through ordinary player damage or trigger hit-based relics/statuses from its HP payment.
- HP=1 cannot open domain. No challenge effect may lower HP below 1 through the sacrifice action.

## 7. Contamination hazards

- Start at elapsed 150 seconds.
- Cycle every 18 seconds: 2.0-second warning, 4.0-second active hazard, then 12.0-second recovery.
- Choose one of three predefined sectors deterministically from run seed and cycle index; do not use unseeded random selection.
- Hazard is a visible ground zone with a 0.5-second grace on first entry; after grace, deal 1 HP per 1.5 seconds using an accumulator (not per-frame rounded damage).
- Keep at least 35% of the arena free of active contamination and preserve a continuous route to at least one node.
- Blood Domain can cleanse active contamination inside its radius once per zone; cleansing suppresses that zone for the remainder of the current cycle only.
- Hazard damage must be tagged `crimson_contamination`, tracked separately, and must not be counted as blood sacrifice.
- Do not stack multiple hazard damage sources on one frame; cap at one contamination damage event per 1.5 seconds.

## 8. Boss: Pulseless Core

Spawn once at elapsed 240 seconds. Boss uses existing boss dictionary/hit/death/result pipeline; the runner owns its state, attack scheduling and visuals.

First-pass baseline (difficulty multipliers apply through existing difficulty config; tune only after playtests):
- Base HP: 1,350 normal; hard/extreme apply existing HP multiplier.
- Contact damage: use existing boss damage convention; no new contact damage path.
- Attack cycle begins 2.5 seconds after spawn; attacks are separated by at least 3.5 seconds.
- Boss remains targetable throughout except during its explicitly telegraphed invulnerability windup; no permanent shield lock.

Attacks:
1. **Vessel Sever**: 0.9-second warning line targets the nearest active node (if none active, targets a fixed arena lane). On impact, disable that node for 5 seconds; does not reduce integrity. If player is in the impact line, apply normal boss hit once.
2. **Blood Surge**: 1.1-second ground warning, then a 90-degree fan/sector burst; player can leave the marked area. Hit at most once per attack instance.
3. **Reverse Circulation**: 1.4-second charge; boss gains a shield equal to 8% max HP for up to 4 seconds. During charge the core is exposed: valid Semmelweis damage interrupts the cast; if not interrupted, shield appears. Shield cannot refresh while active and has a 12-second cooldown.
- If all three nodes are active when Reverse Circulation starts, apply the once-per-run node reward: charge becomes 2.4 seconds and shield becomes 6.8% max HP.
- Boss HP reaching zero before timeout is victory; no separate node objective gate.
- At 30% HP, shorten the next attack delay to 2.8 seconds, but never overlap warning zones or create an unavoidable sequence.
- Adds are capped at 6 living ordinary enemies during boss phase; use normal spawns only to refill below cap.
- All attack IDs are unique per cast; player can be hit at most once per attack instance.
- Boss attacks, warnings, shield, and timers clear on boss death, timeout, player death, retry or exit.

## 9. Challenge-only branches

Register six branch entries in the challenge pool: three primary choices and three follow-up evolutions. Branch levels/evolutions are stored only in the current run skill state.

The pool also keeps the hero's own bolt branch (`coagulation`) and its two evolutions, and names it in `"focus"`. The pool **replaces** the character table, so without it `lv("coagulation")` stays 0 and Pulseless Core cannot be killed inside the 60-second window. Measurements and the reasoning are in `docs/CRIMSON_BALANCE_BASELINE.md`.

| Branch | Primary effect | Follow-up evolution |
|---|---|---|
| Blood Return | Valid ordinary kills have 20% chance to refund +1 blood; internal cooldown 2.0 s. | Node Mending: first activation of each node heals 3% max HP; max 9% per run. |
| Domain Resonance | Domain pulse deals +15% damage to enemies within 90 px of an active node. | Expanding Pulse: pulse hitting 3+ enemies increases next pulse radius 15%; one pending stack only. |
| Rune Proliferation | Valid bolt hit has 15% chance to leave a rune at target; 1.5 s per-target cooldown; max 8 challenge runes. | Chain Detonation: when two or more runes hit the same ordinary-enemy cluster, one extra burst; boss extra damage capped at 2% max HP per proc, 4-second cooldown. |

- Follow-up requires its parent branch at the required level.
- Branch effects do not change the global Semmelweis branch table or 12 permanent evolutions.
- Any generated rune must use the existing rune hit/damage pipeline or a shared helper; never call itself recursively.
- Runes created by this challenge branch have a distinct source ID and are excluded from blood gain unless explicitly intended.
- Ensure each effect has a hard cap and per-target/per-run cooldown. No infinite heal, blood, rune, pulse, or boss-damage loop.
- If the existing upgrade picker only supports six branches/two evolutions each, adapt the pool format rather than adding a new picker.

## 10. Unlock and save transaction

The current profile defaults list six unlocked heroes and does not include Semmelweis. Preserve that principle and add a single authoritative unlock check.

- Semmelweis must be removed from any unconditional role-select/default unlock path. Do not remove her from the character data table or codex content.
- All entry paths must validate unlock: role select, random selection, quick retry, direct run creation, survival, infinite, and every challenge other than this one.
- Only a run with `mode_id == challenge`, `challenge_id == crimson_circulation`, `hero_id == semmelweis` may use trial authorization while locked.
- On valid first victory, add `semmelweis` to `profile.unlocks.heroes` and write profile using `SaveManager.save_profile()` existing verified backup/rollback path.
- Do not show victory/unlock UI until profile write returns success. If write fails, keep challenge victory result but mark unlock pending and offer safe retry; do not report unlocked.
- Save unlock and challenge result/reward ledger consistently and idempotently. Prefer extending the existing reward-event transaction/ledger so a retry cannot duplicate rewards. Inspect RecordStore/Profile boundaries before implementation; if they cannot be committed atomically, define recovery marker and test both crash windows.
- Existing users with legacy profiles must not receive Semmelweis automatically during migration. Existing six hero unlocks and unknown keys must remain intact.
- Once unlocked, the character remains unlocked even if challenge records are reset or corrupted.
- Challenge retries after unlock still force Semmelweis, but do not change unlock state.

## 11. UI and presentation

Challenge card:
- Name, 05:00 fixed duration, forced Semmelweis portrait, goal “defeat Pulseless Core”, locked/unlocked label.
- If locked: CTA enters trial; all other character selection screens show locked state and explain the challenge requirement.
- If unlocked: replay remains available from challenge list.

HUD:
- Countdown, blood 0–100, node status (three compact icons with integrity), contamination warning, boss HP after spawn.
- Touch target sizes and contrast follow existing mobile HUD scale; no new always-open panel.
- Node interaction uses a hold/progress ring; do not require a precision tap on a tiny sprite.
- Tutorial prompts are brief, dismissible and re-openable from pause rules.
- Visual language: dark medical facility, crimson vascular lines, distinct heart/artery nodes, high-contrast warning shapes; avoid color-only communication.
- All effects use pixel-art-compatible nearest filtering and respect existing VFX caps.

## 12. Metrics and challenge records

Add challenge metrics with stable names:
- `crimson_nodes_activated`
- `crimson_node_breaks`
- `crimson_blood_spent_nodes`
- `crimson_blood_returned`
- `crimson_contamination_damage`
- `crimson_boss_spawn_time`
- `crimson_boss_kill_time`
- `crimson_boss_interrupts`
- `crimson_domain_cleanses`
- `crimson_branches_selected`

Store summary through existing RecordStore. Rating is cosmetic and does not gate character unlock:
- Clear: boss defeated before deadline.
- Bronze: clear.
- Silver: clear + at least 2 nodes activated + no more than 8 contamination damage.
- Gold: clear + all 3 nodes activated at least once + boss interrupted at least once + no more than 4 contamination damage.
Do not require a particular branch or flawless run. If current rating system expects bronze/silver/gold conditions, declare all three in ModeRegistry config.

## 13. Test plan

Create `tests/crimson_circulation_regression.gd` and include it in the local test runner and GitHub Actions workflow when workflow permissions allow.

Required coverage:
1. Registry config completeness and fixed hero/map/time/pool.
2. Pool cannot load outside exact challenge+hero context.
3. Locked Semmelweis denied in all modes and entry paths.
4. Locked Semmelweis trial authorization allowed only in Crimson Circulation.
5. Timer start, pause, resume, stage transitions and exact 300-second timeout.
6. Same-frame death/timeout/boss-kill arbitration.
7. Deterministic node positions and map-boundary safety.
8. Node interaction range, hold completion, cancellation and payment timing.
9. First activation 20 blood; reactivation 15; insufficient blood cannot complete.
10. Node integrity, enemy cooldown, disable duration, reset and reactivation.
11. Node effects and 2-node capped blood return; no return beyond 20 per run.
12. Heart-node multiplier rounding and no multiplication of scripted returns.
13. Domain HP=1 safety and no blood from sacrifice/runes/area/environment sources.
14. Contamination deterministic sector selection, warning/active/recovery timing, grace, accumulator and safe-route invariant.
15. Domain cleanses each zone once per cycle and cannot permanently clear future cycles.
16. Boss spawn once at 240 seconds, HP/difficulty scaling and add cap.
17. Each boss attack warning, hit-once rule, cooldown, node disable and shield interrupt.
18. All-three-node one-time Reverse Circulation bonus.
19. Branch parent/evolution requirements, caps, cooldowns, non-recursion and boss damage cap.
20. Victory unlock writes to profile and survives restart.
21. Death, timeout, voluntary exit, crash simulation and write failure do not falsely unlock.
22. Save failure recovery can retry without duplicate record/reward.
23. Legacy profile migration preserves existing unlocks and does not auto-unlock Semmelweis.
24. Unlocked Semmelweis remains unlocked if challenge records are cleared.
25. Challenge → survival → infinite → other challenge → challenge cleanup isolation.
26. UI card/HUD content audit, narrow viewport layout and touch interaction hooks.
27. Deterministic seed replay produces identical node/hazard sequence.
28. Runtime smoke for full 5-minute clear, timeout, death, and boss same-frame boundary.

## 14. Implementation sequence

A. Unlock gate first: profile default/migration audit, all entry-point checks, temporary challenge authorization, dedicated unlock transaction and tests. This prevents the existing immediately-selectable state from persisting during later work.

B. Registry and challenge runner: add metadata, fixed map, pool namespace, timer/stage machine, node state and contamination. Keep the runner isolated and reset-safe.

C. Boss and branch runtime: boss entity hooks, telegraphs, attack instance IDs, branch effects and strict caps.

D. HUD and onboarding: card lock state, trial entry, node interaction, compact HUD, result/unlock presentation.

E. Regression and CI: complete test matrix, add workflow commands if permissions permit, run Godot import/parser/headless boot and all existing suites.

F. Balance and device acceptance: test normal/hard/extreme, first-run learning, node strategies, Boss time-to-kill, touch readability, performance and save persistence on Android.

No phase is considered complete merely because source audits or headless parsing pass. The unlock flow and challenge must pass behavior regressions; Android visual/touch/save acceptance remains a separate gate.
