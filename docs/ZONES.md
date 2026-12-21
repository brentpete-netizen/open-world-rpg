# Zone 1

Proper name: TBD. Candidates: Briarwood Overlook, Strawberry Vale. This document calls it Zone 1 until a name is chosen.

Size: about 250 m by 250 m.

Visual vibe: cozy-but-dangerous sunlit wilderness. Pine forest in the center, gentle hills to the north, stream-fed strawberry fields to the south, and a dramatic rocky cliff overlook to the east.

Compass placement below is the layout. It is not a forced path the player must walk in order.

## Points of interest

### Safe Haven (southwest)

Player spawn camp.

- Campfire
- First Quest NPC
- Wagon Vendor
- Guard

Enemies leash and reset if they are pulled here. That camp reset is separate from each enemy's `leash_radius` in `data/enemies.csv`. The camp is not a damage-immune bubble, and weapons are not forced to stay sheathed.

The Goblin Camp portal is also in the southwest. The camp sits inland. The portal sits on the zone edge, outside the leash-reset camp. That split is a proposal until the Phase 0 review ticket accepts it.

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

## First quest stub

The First Quest NPC sends the ranger to push Field Badgers out of the strawberry rows. Wolves and the Den Mother are the road beyond that. The overlook is a warning, not an objective. Spoken lines are a later lore ticket.
