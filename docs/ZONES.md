# Briarwood Overlook

Zone 1. About 250 m by 250 m.

Visual vibe: cozy-but-dangerous sunlit wilderness. Pine forest in the center, gentle hills to the north, stream-fed strawberry fields to the south, and a dramatic rocky cliff overlook to the east.

Compass placement below is the layout. It is not a forced path the player must walk in order.

Greybox axes: origin at the zone center, +X east, -Z north. Southwest is negative X and positive Z. Volumes and the camp spawn are in `data/zones/briarwood_overlook.json`.

## Points of interest

### Safe Haven (southwest)

Player spawn camp.

- Campfire, with the mapped campfire model
- Zeelaah
- Wagon Vendor
- Guard

Enemies leash and reset if they are pulled here. That camp reset is separate from each enemy's `leash_radius` in `data/enemies.csv`. The camp is not a damage-immune bubble, and weapons are not forced to stay sheathed.

The Goblin Camp portal is on the southwest edge of the zone, outside the leash-reset camp. Safe Haven sits inland of that portal.

### Forested Area (center)

Dense evergreen pines. Authored shade triggers set `in_tree_shade`, which is the condition for Nature's Repose. The buff ticks only while that condition is true.

### Strawberry Fields (south, across the stream)

Low-level starter hunting ground. Field Foxes (`badger_01`) patrol here. Zone area id: `strawberry_fields`.

### Wildlife Path and Hills (northwest and north)

Mid-zone progression. Timber Wolves (`wolf_01`) patrol both flanks. The path climbs to the Wolf Den cave. Zone area id for the wolves: `wildlife_path`.

### Wolf Den (north)

Cave at the end of the wildlife path. The Den Mother (`wolf_alpha`) guards the den. Zone area id: `wolf_den`.

### Rocky Cliff Overlook (east)

Scenic vista over the Low Lands. The Cliff Stalker (`big_bad_01`) uses the stag model and patrols from the northeast to this overlook, pauses to survey the valley, then patrols back. That loop is the `patrol_pause_overlook` behavior. Zone area id: `rocky_cliff_overlook`.

The Cliff Stalker is the kill target of **The Stalker on the Cliff**, after the den quest. Players can see it and avoid it until they take that quest.

## Zone portals

The southeast Low Lands portal loads Zone 2. Returning from the Low Lands places the ranger at `from_zone_02`, northwest of the portal. Goblin Camp and Lake stay locked and blocked. They are visible. No destination is loaded.

| Edge | Destination | Role |
| --- | --- | --- |
| Southeast | Low Lands | Zone 2 |
| Southwest | Goblin Camp | Future zone, on the edge outside Safe Haven |
| Northeast | Lake | Future zone |

## Quests

Spoken lines, counts, and rewards are in `data/quests.json`. Zeelaah at Safe Haven gives all three.

- **Pests in the Berries.** Field Foxes in the strawberry fields, across the stream. Bring back 3 Fox Pelts.
- **The Den in the Hills.** After the berry quest. Follow the wildlife path north and kill the Den Mother.
- **The Stalker on the Cliff.** After the den quest, at level 4. Climb the eastern overlook and kill the Cliff Stalker.

# Low Lands

Zone 2. About 500 m by 500 m. X and Z run from -250 to 250.

Visual vibe: dry golden grassland, rocky rises, corn farms, and a walled outpost. Fog is depth-based: it begins near 120 m and is full near 260 m, with a warm golden-ochre horizon so the watchtower still reads from the Crossroads. Zone 1 keeps `data/atmosphere.json`. The Low Lands overrides live in `data/zones/zone_02.json`.

Greybox axes match Zone 1: origin at the zone center, +X east, -Z north. Layout, spawns, gather nodes, cows, and the outpost safe box are in `data/zones/zone_02.json`.

## Points of interest

### NW Entrance (`-160, 4, -160`)

Arrival from Briarwood Overlook. Spawn point `from_zone_01` and the return portal to Zone 1 sit here. Death respawn is inside All Hands Outpost, not at this entrance.

### Rocky Ground (north and center)

From about `(-65, 2, -165)` to `(75, 2, -35)`. Pebbles, boulders, and dead trees. Dead trees have no `ShadeZone`. Eight Angry Alpacas (`alpaca_01`) use `patrol_pack` here. Zone area id: `rocky_terrain`.

### Western Grass

From about `(-185, 0, 35)` to `(-135, 0, 150)`. Tall grass, six Fresh Grass gather nodes, and eight Lowland Boars (`boar_01`) using `patrol_short`. Zone area id: `western_grass`. Living trees here cast shade.

### Lost Traveller (`-60, 0, 40`)

Gives **Hides for the Road**.

### Zeblun's Farm (`-110, 0, 175`)

Farmhouse, porch, and a fenced `CowPenArea`. Farmer Zeblun gives **Cows in the Corn** and, after that, **Bulls at the Fence**. Living trees near the farmhouse cast shade.

### Corn Fields

From about `(-25, 0, 175)` to `(75, 0, 190)`. Corn stalks are colored meshes. Three stray cows wander here. Holding Fresh Grass within 4 m makes a cow follow. Leading it into Zeblun's pen consumes one Fresh Grass and counts toward the cow quest.

### Crossroads (`25, 0, 90`)

A rock path runs east-southeast from here to the outpost southwest gate.

### Bull Range

From about `(125, 1, -75)` to `(205, 2, -15)`. Six Angry Bulls (`bull_01`) use `patrol_wide`. Redhorn the Stampede (`bull_boss`) uses `patrol_boss` on the far northeast edge. Zone area ids: `outpost_north` and `outpost_ne`.

### All Hands Outpost (`160, 0, 110`)

Walled compound about 60 m by 55 m. Watchtower on the northwest corner. Southwest gate opens onto the rock path. The interior `SafeZone` is a box covering the compound, so a pulled enemy resets anywhere inside the walls. Death respawn is inside that safe zone. Living trees in the courtyard cast shade.

Outpost NPCs and services:

- Innkeeper Maren: rest for 5 copper to full HP, optional rest until Morning, and **Stew for the Inn**
- Captain Harlan: **Redhorn's Bounty**
- Smithy Bram: sells Steel Spear and Leather Vest
- Scoutmaster Kael: **A Ranger's Edge**, which unlocks Snare Trap on key 6
- Quartermaster Tamsin: buys pelts, hides, cuts, and horns; sells Health Potion and Spiced Boar Stew
- Two gate guards

## Zone portals

| Edge | Destination | Role |
| --- | --- | --- |
| Northwest | Briarwood Overlook | Return to Zone 1 |

## Quests

Spoken lines, counts, and rewards are in `data/quests.json`.

- **Hides for the Road.** Lost Traveller. Collect 4 Alpaca Hides. Rewards 180 XP, 45 copper, and the Alpaca Cloak.
- **Cows in the Corn.** Farmer Zeblun. Gather Fresh Grass and pen 3 stray cows. Rewards 200 XP, 50 copper, and three Health Potions.
- **Bulls at the Fence.** Farmer Zeblun, after the cow quest, at level 6. Kill 4 Angry Bulls. Rewards 260 XP, 70 copper, and Zeblun's Spear.
- **Stew for the Inn.** Innkeeper Maren. Collect 5 Boar Cuts. Rewards 190 XP, 55 copper, and three Spiced Boar Stews.
- **A Ranger's Edge.** Scoutmaster Kael. Kill 3 Angry Alpacas with Thrown Spear. Rewards 220 XP and unlocks Snare Trap.
- **Redhorn's Bounty.** Captain Harlan, at level 8. Kill Redhorn the Stampede. Rewards 450 XP, 150 copper, and the Warden Spear.

## Missing models

These stay stylized colored meshes until models are added: boar, corn, farmhouse, inn, watchtower, wall, and blacksmith buildings.
