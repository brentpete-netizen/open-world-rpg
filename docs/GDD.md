# Game design document

Working title: **Open World RPG**. Zone 1 is **Briarwood Overlook**.

## Player fantasy

A single-player ranger moves through a small sunlit wilderness, hunting wildlife and skirting a larger threat that watches the valley. Briarwood Overlook is about 250 m by 250 m. Later zones are separate modules reached through portals.

## Platform and controls

- Single-player.
- PC and Mac.
- Mouse and keyboard.
- Real-time combat. Spear Jab toggles a continuous melee auto-attack while a hostile is targeted, and it turns off when that encounter ends.
- Keys 1–6 use the action bar loaded from `data/skills.json`. Nature's Strike unlocks at level 5. Snare Trap unlocks after A Ranger's Edge.
- I opens the inventory. E interacts with a nearby NPC or the wagon.
- Movement: W and S walk forward and back. A and D turn the character. Hold the left mouse button and A or D to strafe.
- Camera: third-person follow. Free cursor by default. Hold left-click to steer the walk direction. A quick left-click targets an enemy, or talks to an NPC or the wagon within interact range. Tab targets the nearest enemy in sight, then cycles to the next nearest. The current target shows a ground halo and its name on the HUD. Mouse button 4 toggles auto-run. Hold right-click to look around while movement stays on the saved heading. Release swings the camera back behind the character.

## Presentation

Low-poly stylized 3D with modern lighting. The Godot project uses the Forward+ renderer.

Briarwood Overlook should feel cozy and dangerous at the same time: pine forest in the center, gentle hills to the north, stream-fed strawberry fields to the south, and a rocky cliff overlook to the east.

## Engine

Godot 4.8 Standard with GDScript. Scripts belong in `src/`. The Godot project root is this repository, so `data/` and `art/` import as `res://data` and `res://art`. `docs/` is excluded from the import.

Zones do not fork core systems. Movement, camera, combat, inventory, interaction, and save stay zone-agnostic. A zone contributes scenes, encounters, and data.

## Data

Stats, prices, cooldowns, ranges, and enemy numbers are not hardcoded. They load from `/data/`.

- `data/enemies.csv` holds Briarwood Overlook enemies. `attack_speed` is seconds between attacks. A higher number is a slower swing. `leash_radius` is how far that enemy will chase from home. `respawn_time_s` is how long that enemy stays dead before returning to its home spawn.
- `data/skills.json` is the ranger action bar, slots 1–6. The field `resource_cost` is stamina.
- `data/items.json` is the item catalog. `value_copper` is the price in copper.
- `data/quests.json` holds objectives, rewards, level gates, and spoken lines.
- `data/player.json` holds walk speed, turn speed, jump velocity, gravity, mouse sensitivity, the camera boom, the left-click steer threshold, the camera return time, interact range, starting level, starting max HP, starting copper, the level cap, the XP table, the level-up bands, the starting kit, the death overlay time, and `hp_regen_per_s` by level.
- `data/loot.json` maps an enemy id to the item that enemy drops.
- `data/combat.json` holds enemy attack range, move speed, gravity, the copper dropped on a kill, the target pick and halo sizes, the default nameplate height, and the nameplate clearance above a model.
- `data/models.json` maps actor, campfire, and strawberry-field visuals. Field Foxes use the fox model on `badger_01`. The Cliff Stalker uses the stag model and its own move speed. Safe Haven uses the campfire model. The strawberry rows use the flower and flowering-bush models.
- `data/zones/zone_01.json` holds the Zone 1 greybox volumes, interact markers, the camp spawn, the campfire respawn point, and the enemy spawn rows.
- `data/zones/zone_02.json` holds the Low Lands layout, gather nodes, cows, outpost safe box, inn rest numbers, and Zone 2 atmosphere overrides.
- `data/vendors.json` names each vendor and whether that vendor buys loot.

Level 1 max HP is 100. Starting copper is 0. The stamina pool size is not set. Do not invent the stamina pool in code or in this document's tables. Add it to data when it is decided.

## Ranger starter kit

| Slot | Skill | Type | Effect |
| --- | --- | --- | --- |
| 1 | Spear Jab | `melee_auto_attack` | 12 damage, 2.5 m, 1.4 s cooldown, no stamina. Toggles continuous auto-attack while a living hostile is targeted. It turns off when that encounter ends. |
| 2 | Thrown Spear | `ranged_pull` | 16 damage, 20 m, 6 s cooldown, 10 stamina. Damages a distant target and pulls its aggro, even outside that enemy's `aggro_radius`. |
| 3 | Nature's Repose | `buff_conditional_heal` | 15 s buff. Heals 4 HP every 1.5 s. 20 s cooldown. Ticks only while `in_tree_shade` is true. |
| 4 | Health Potion | `consumable_heal` | Restores 40 HP immediately. 15 s cooldown. |
| 5 | Nature's Strike | `strike_heal` | Unlocks at level 5. Hits a target in Spear Jab range for the ranger's current weapon damage and heals the ranger the same amount. 6 s cooldown. |
| 6 | Snare Trap | `snare_root` | Unlocks after A Ranger's Edge. Hits a target within 12 m for 10 damage and roots it for 4 s. 16 s cooldown. A rooted enemy cannot move or attack until the root ends. |

Nature's Repose uses authored shade triggers under the pines in the center of Briarwood Overlook. The buff ticks only while `in_tree_shade` is true. The ranger also recovers HP over time at the `hp_regen_per_s` rate for the current level in `data/player.json`: 2.0 at level 1, rising by 0.15 each level to 9.35 at level 50.

The action bar reads `data/skills.json`. Spear Jab and Thrown Spear damage the current target when it is in range. Damage is the skill damage plus base damage plus the equipped weapon's `damage_bonus`. A surviving hit provokes that enemy, and a provoked enemy keeps chasing until its leash breaks. Thrown Spear still spends no stamina, because the pool size is unset. Nature's Repose and the Health Potion change HP, up to max HP. A Health Potion is consumed from the bag.

The Health Potion lives in two files. `data/skills.json` is the action-bar use: slot 4, heal 40, cooldown 15 s. `data/items.json` is the stack the wagon sells: heal 40, 10 copper, `vendor_stock`. The heal amounts match. Price and stock stay on the item.

## Gear and copper

The starter weapon is the Weathered Hunting Spear (`wooden_spear`). It is held in `main_hand`. Its `damage_bonus` is 0, so Spear Jab stays 12 and Thrown Spear stays 16. `damage_bonus` adds to both of those skills while that spear is equipped. The Iron-Tipped Spear adds 3. Neither spear has `vendor_stock`, so the wagon does not sell them. The iron spear is the reward for **Pests in the Berries**.

The Traveler's Cloak is `back` armor with `max_hp_bonus` 15. The wagon sells it for 30 copper. Equipping it raises max HP by 15.

Low Lands gear: Alpaca Cloak (`back`, +28 HP), Zeblun's Spear (+7), Steel Spear (+6, Smithy Bram, 55 copper), Leather Vest (`chest`, +35 HP, Smithy Bram, 48 copper), and Warden Spear (+11). Spiced Boar Stew restores 65 HP and is sold by Quartermaster Tamsin for 14 copper. The Health Potion stays 10 copper and is sold by the Zone 1 wagon and by Tamsin.

The wagon also sells Moldy Leather for feet, hands, head, chest, legs, and arms. Each piece has `max_hp_bonus` 15 and costs 30 copper.

`value_copper` is the price. The wagon sells items marked `vendor_stock` at that price. It pays that price for a Fox Pelt (6) and a Timber Wolf Pelt (12). There is no separate sell rate. Starting copper is 0. Wagon stock counts are still unset, so this pass sells those items with no stock limit.

A kill awards the enemy's `xp_reward`, 3–8 copper, and the item in `data/loot.json` when that enemy has a drop. Field Foxes drop a Fox Pelt. Timber Wolves and the Den Mother drop a Timber Wolf Pelt. The Cliff Stalker drops no pelt. **Pests in the Berries** counts Fox Pelts in the bag and removes 3 on turn-in.

## Quests

All three quests are given by Zeelaah (`first_quest_npc`) at Safe Haven. Spoken lines stay in `data/quests.json`. The ranger starts at level 1. The level cap is 50. The XP needed to leave levels 1–4 is 100, 250, 450, and 700. Each later requirement rises by 50, up to 2950 to leave level 49. A level-up restores HP to full and shows `LEVEL UP!`. Reaching levels 2–10 adds 20 max HP and 2 damage. Levels 11–20 add 25 max HP and 2.5 damage. Each later decade through level 50 raises those gains by 25%. `min_level` is enforced. `rewards.xp` and `rewards.copper` are payouts. Each entry in `rewards.item_ids` grants one item, so two `health_potion` entries grant two potions.

- **Pests in the Berries** (`q_strawberry_badgers`), minimum level 1. Collect 3 Fox Pelts from Field Foxes across the stream. Rewards 50 XP, 15 copper, and the Iron-Tipped Spear.
- **The Den in the Hills** (`q_wolf_den`), minimum level 2, after Pests in the Berries is complete. Kill the Den Mother (`wolf_alpha`) once. Rewards 150 XP, 40 copper, and two Health Potions. The offer line points the ranger at pine shade if the wolves swarm.
- **The Stalker on the Cliff** (`q_cliff_stalker`), minimum level 4, after The Den in the Hills is complete. Kill the Cliff Stalker (`big_bad_01`) once. Rewards 250 XP, 60 copper, and a Traveler's Cloak.

## Safe Haven

Safe Haven is the player spawn, inland in the southwest of Briarwood Overlook. It has a campfire model with the night glow, Zeelaah, the Wagon Vendor, and a Guard. The Goblin Camp portal is on the southwest edge, outside this camp. At 0 HP the ranger sees `You have fallen...` for 2 seconds, enemies drop aggro, and the ranger wakes at the campfire with full HP. Esc opens a pause menu with named character saves, Load, and Quit. Saves live under `user://saves/`. An older `user://savegame.json` is copied into a named slot the first time the game runs.

Enemies that are pulled into the camp leash and reset. That reset is separate from each enemy's `leash_radius`. The camp is not a damage-immune bubble, and weapons are not forced to stay sheathed.

## The first threat and the landmark

Five Field Foxes hunt the strawberry fields. Five Timber Wolves patrol the wildlife path and hills. The Den Mother guards the wolf den. A dead enemy returns at its home spawn after its `respawn_time_s`.

The Cliff Stalker patrols from the northeast to the east overlook, pauses to survey the Low Lands, and patrols back. It is the kill target of **The Stalker on the Cliff**, after the den quest. Players can still see it and avoid it until they take that quest.

## What this version does not include

- Stamina pool size.
- How many potions and cloaks the wagon carries.
- Loaded destinations for the Goblin Camp and Lake portals. Those exits stay locked.

## Low Lands

Zone 2 is the Low Lands, about 500 m by 500 m. The ranger arrives at the NW Entrance from Briarwood Overlook, can follow the Crossroads rock path to All Hands Outpost, and returns through the NW portal. Death respawn is inside the outpost. Innkeeper Maren restores full HP for 5 copper and can advance the clock to Morning. Smithy Bram and Quartermaster Tamsin keep their own stock, separate from the Zone 1 wagon.
