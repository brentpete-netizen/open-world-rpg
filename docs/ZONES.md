# Briarwood Overlook

Zone 1. About 250 m by 250 m.

Visual vibe: cozy-but-dangerous sunlit wilderness. Pine forest in the center, gentle hills to the north, stream-fed strawberry fields to the south, and a dramatic rocky cliff overlook to the east.

Compass placement below is the layout. It is not a forced path the player must walk in order.

Greybox axes: origin at the zone center, +X east, -Z north. Southwest is negative X and positive Z. Volumes and the camp spawn are in `data/zones/briarwood_overlook.json`.

## Points of interest

### Safe Haven (southwest)

Player spawn camp.

- Campfire
- First Quest NPC
- Wagon Vendor
- Guard

Enemies leash and reset if they are pulled here. That camp reset is separate from each enemy's `leash_radius` in `data/enemies.csv`. The camp is not a damage-immune bubble, and weapons are not forced to stay sheathed.

The Goblin Camp portal is on the southwest edge of the zone, outside the leash-reset camp. Safe Haven sits inland of that portal.

### Forested Area (center)

Dense evergreen pines. Authored shade triggers set `in_tree_shade`, which is the condition for Nature's Repose. The buff ticks only while that condition is true.

### Strawberry Fields (south, across the stream)

Low-level starter hunting ground. Field Badgers (`badger_01`) patrol here. Zone area id: `strawberry_fields`.

### Wildlife Path and Hills (northwest and north)

Mid-zone progression. Timber Wolves (`wolf_01`) patrol both flanks. The path climbs to the Wolf Den cave. Zone area id for the wolves: `wildlife_path`.

### Wolf Den (north)

Cave at the end of the wildlife path. The Den Mother (`wolf_alpha`) guards the den. Zone area id: `wolf_den`.

### Rocky Cliff Overlook (east)

Scenic vista over the Low Lands. The Cliff Stalker (`big_bad_01`) patrols from the northeast to this overlook, pauses to survey the valley, then patrols back. That loop is the `patrol_pause_overlook` behavior. Zone area id: `rocky_cliff_overlook`.

The Cliff Stalker is a landmark the player can see and avoid. It is not the target of the first quest.

## Future zone portals

Locked and blocked through Phase 2. They are visible. No destination is loaded.

| Edge | Destination | Role |
| --- | --- | --- |
| Southeast | Low Lands | Potential Zone 2 |
| Southwest | Goblin Camp | Future zone, on the edge outside Safe Haven |
| Northeast | Lake | Future zone |

## Quests

Spoken lines, counts, and rewards are in `data/quests.json`. The First Quest NPC at Safe Haven gives both.

- **Pests in the Berries.** Field Badgers in the strawberry fields, across the stream. Bring back 3 pelts.
- **The Den in the Hills.** After the berry quest. Follow the wildlife path north and kill the Den Mother. The overlook and the Cliff Stalker stay a warning, not an objective.
