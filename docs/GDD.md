# Game design document

Working title: **Open World RPG**. Zone 1 is **Briarwood Overlook**.

## Player fantasy

A single-player ranger moves through a small sunlit wilderness, hunting wildlife and skirting a larger threat that watches the valley. Briarwood Overlook is about 250 m by 250 m. Later zones are separate modules reached through portals.

## Platform and controls

- Single-player.
- PC and Mac.
- Mouse and keyboard.
- Real-time combat. Spear Jab toggles a continuous melee auto-attack while a hostile is in range.
- Camera: third-person follow.

## Presentation

Low-poly stylized 3D with modern lighting. The Godot project uses the Forward+ renderer.

Briarwood Overlook should feel cozy and dangerous at the same time: pine forest in the center, gentle hills to the north, stream-fed strawberry fields to the south, and a rocky cliff overlook to the east.

## Engine

Godot 4 with GDScript. Scripts belong in `src/`. The Godot project root is this repository, so `data/` and `art/` import as `res://data` and `res://art`. `docs/` is excluded from the import.

Zones do not fork core systems. Movement, camera, combat, inventory, interaction, and save stay zone-agnostic. A zone contributes scenes, encounters, and data.

## Data

Stats, prices, cooldowns, ranges, and enemy numbers are not hardcoded. They load from `/data/`.

- `data/enemies.csv` holds Briarwood Overlook enemies. `attack_speed` is seconds between attacks. A higher number is a slower swing. `leash_radius` is how far that enemy will chase from home.
- `data/skills.json` is the ranger action bar, slots 1–4. The field `resource_cost` is stamina.
- `data/player.json` holds walk speed, jump velocity, gravity, mouse sensitivity, and the camera boom. It does not hold max HP or the stamina pool.
- `data/zones/briarwood_overlook.json` holds the greybox volumes and the camp spawn.

Player max HP is not set. The stamina pool size is not set. Do not invent either number in code or in this document's tables. Add them to data when they are decided.

## Ranger starter kit

| Slot | Skill | Type | Effect |
| --- | --- | --- | --- |
| 1 | Spear Jab | `melee_auto_attack` | 12 damage, 2.5 m, 1.4 s cooldown, no stamina. Toggles continuous auto-attack while a hostile is in range. |
| 2 | Thrown Spear | `ranged_pull` | 16 damage, 20 m, 6 s cooldown, 10 stamina. Damages and pulls a distant target. |
| 3 | Nature's Repose | `buff_conditional_heal` | 15 s buff. Heals 4 HP every 1.5 s. 20 s cooldown. Ticks only while `in_tree_shade` is true. |
| 4 | Health Potion | `consumable_heal` | Restores 40 HP immediately. 15 s cooldown. |

Nature's Repose uses authored shade triggers under the pines in the center of Briarwood Overlook.

The Health Potion has no price in `data/skills.json`. The Wagon Vendor sells it. The price is a later data ticket, not a number to guess here.

## Safe Haven

Safe Haven is the player spawn, inland in the southwest of Briarwood Overlook. It has a campfire, the First Quest NPC, the Wagon Vendor, and a Guard. The Goblin Camp portal is on the southwest edge, outside this camp.

Enemies that are pulled into the camp leash and reset. That reset is separate from each enemy's `leash_radius`. The camp is not a damage-immune bubble, and weapons are not forced to stay sheathed.

## The first threat and the landmark

Field Badgers in the strawberry fields are the starter hunt. Timber Wolves patrol the wildlife path. The Den Mother guards the wolf den.

The Cliff Stalker is a landmark, not the first quest kill. It patrols from the northeast to the east overlook, pauses to survey the Low Lands, and patrols back. Players can see it and avoid it.

## What this version does not include

- Player max HP and stamina pool size.
- Health Potion price and starting gold.
- Loaded destinations for the Low Lands, Goblin Camp, and Lake portals. Those exits stay locked through Phase 2.
