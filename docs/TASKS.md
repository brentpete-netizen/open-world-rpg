# Tasks

Statuses are `todo`, `doing`, and `done`.

New work uses a branch named `<tag>/<short-name>`. The tag matches the ticket tag: `code`, `data`, `lore`, or `review`. When a status changes, update this file in the same change.

## Phase 0 — Foundation

Tickets landed by the initial commit are `done`. `attack_speed` is seconds between attacks. `respawn_time_s` is how long a dead enemy stays gone.

- **P0-LORE-GDD** — [LORE] Write the game design doc. Status: `done`. Branch: `lore/gdd`.
- **P0-LORE-ZONES** — [LORE] Write the Zone 1 spec. Status: `done`. Branch: `lore/zone-1-spec`.
- **P0-DATA-STARTER** — [DATA] Seed Zone 1 enemies and the Ranger skill bar. Status: `done`. Branch: `data/starter-kit`.
- **P0-CODE-SKELETON** — [CODE] Add the Godot 4 project skeleton. Status: `done`. Branch: `code/godot-skeleton`.
- **P0-REVIEW-ZONE-LAYOUT** — [REVIEW] Confirm the Zone 1 name and the southwest camp-versus-portal placement. Zone 1 is Briarwood Overlook. Safe Haven is inland; the Goblin Camp portal is on the southwest edge. Status: `done`. Branch: `review/zone-1-layout`.

## Phase 1 — Playable slice

- **P1-CODE-CONTROLLER** — [CODE] Third-person mouse-and-keyboard controller. Greybox of Briarwood Overlook is the main scene. Status: `done`. Branch: `code/third-person-controller`.
- **P1-CODE-CAMERA** — [CODE] Free cursor by default. Hold left-click to steer the walk direction. A quick left-click targets an enemy. Hold right-click to look around without changing that heading, then the camera swings back. Status: `done`. Branch: `code/free-cursor-camera`.
- **P1-CODE-SKILLS** — [CODE] Load the action bar from `data/skills.json`. Keys 1–4 on the Briarwood player. Status: `done`. Branch: `code/skill-loader`.
- **P1-CODE-SPAWNS** — [CODE] Spawn enemies from `data/enemies.csv`. Eight Zone 1 spawns in `data/zones/zone_01.json`. Status: `done`. Branch: `code/zone1-greybox`.
- **P1-CODE-SHADE** — [CODE] Tree-shade volumes that set `in_tree_shade` for Nature's Repose. Status: `done`. Branch: `code/zone1-greybox`.
- **P1-CODE-CAMP** — [CODE] Safe Haven campfire, First Quest NPC, Wagon Vendor, and Guard, including the camp leash reset. Status: `done`. Branch: `code/zone1-greybox`.
- **P1-CODE-STALKER** — [CODE] Cliff Stalker patrol from the northeast to the overlook, pause to survey the valley, and return. Status: `done`. Branch: `code/zone1-greybox`.
- **P1-DATA-ENCOUNTERS** — [DATA] Zone 1 encounter counts and placements. Five Field Badgers, five Timber Wolves, one Den Mother, one Cliff Stalker. Status: `done`. Branch: `code/respawns-and-save`.
- **P1-LORE-QUEST** — [LORE] Quest lines for Pests in the Berries and The Den in the Hills, in `data/quests.json`. Status: `done`. Branch: `lore/first-quest`.
- **P1-CODE-PROGRESSION** — [CODE] Player level, XP, copper, max HP, and kill loot. Level 1 max HP is 100. Starting copper is 0. Status: `done`. Branch: `code/zone1-rpg-loop`.
- **P1-CODE-INVENTORY** — [CODE] Inventory and equipment on I. Start with the wooden spear and 2 Health Potions. Status: `done`. Branch: `code/zone1-rpg-loop`.
- **P1-CODE-QUESTS** — [CODE] Accept and turn in the Safe Haven quests, with a HUD tracker. Status: `done`. Branch: `code/zone1-rpg-loop`.
- **P1-DATA-RESPAWN** — [DATA] Enemy `respawn_time_s` values, and `q_wolf_den` opens at level 2. Status: `done`. Branch: `code/respawns-and-save`.
- **P1-CODE-RESPAWN** — [CODE] Dead enemies return at their home spawn after `respawn_time_s`. Status: `done`. Branch: `code/respawns-and-save`.
- **P1-CODE-DEATH** — [CODE] At 0 HP, show `You have fallen...`, reset enemy aggro, and respawn at the Safe Haven campfire with full HP. Status: `done`. Branch: `code/respawns-and-save`.
- **P1-CODE-SAVE** — [CODE] Save and load `user://savegame.json`, auto-save on level-up and quest turn-in, and an Esc pause menu with Save, Load, and Quit. Status: `done`. Branch: `code/respawns-and-save`.
- **P1-REVIEW-COMBAT** — [REVIEW] Playtest combat and the shade heal. Status: `todo`. Branch: `review/combat-playtest`.
- **P1-CODE-ATMOSPHERE** — [CODE] Zone 1 day/night cycle, horizon fog, campfire night glow, and a HUD time-of-day label. Tunables live in `data/atmosphere.json`. Status: `done`. Branch: `code/zone1-atmosphere-and-models`.
- **P1-CODE-MODELS** — [CODE] Swap Zone 1 greybox visuals for mapped `.glb`/`.gltf` models while keeping colliders, Area3D, SafeZone, and ShadeZone triggers. Missing slots stay greybox. Status: `done`. Branch: `code/zone1-atmosphere-and-models`.
- **P1-CODE-TARGETING** — [CODE] Distant enemy targeting, a visible target marker, and the target name on the HUD. Status: `done`. Branch: `code/playtest-combat-zone-fixes`.
- **P1-CODE-ATTACK-ANIM** — [CODE] Play the Ranger Throw clip on Spear Jab and Thrown Spear. Map Field Badgers to the fox stand-in. Status: `done`. Branch: `code/playtest-combat-zone-fixes`.
- **P1-CODE-REGEN** — [CODE] Always-on HP recovery around 2 HP/s for levels 1-5, and Spear Jab stops when the encounter ends. Status: `done`. Branch: `code/playtest-combat-zone-fixes`.
- **P1-CODE-CLIFF** — [CODE] Connect the cliff and den ramps, add cliff and den faces, and raise jump height. Status: `done`. Branch: `code/playtest-combat-zone-fixes`.
- **P1-DATA-SPACING** — [DATA] Spread Zone 1 badger and wolf spawns across the fields, path, and hills. Status: `done`. Branch: `code/playtest-combat-zone-fixes`.
- **P1-CODE-HALO** — [CODE] Show a ground halo on the current target. Status: `done`. Branch: `code/playtest-follow-up-fixes`.
- **P1-CODE-RANGED-AGGRO** — [CODE] Ranged hits provoke enemies and hold chase until the leash breaks. Status: `done`. Branch: `code/playtest-follow-up-fixes`.
- **P1-DATA-FOX** — [DATA] Rename Field Badger to Field Fox and Badger Pelt to Fox Pelt in player-facing text. Status: `done`. Branch: `code/playtest-follow-up-fixes`.
- **P1-CODE-AUTORUN** — [CODE] Mouse button 4 toggles auto-run. Status: `done`. Branch: `code/playtest-follow-up-fixes`.
- **P1-CODE-STALKER-MODEL** — [CODE] Map the Cliff Stalker to the stag model. Status: `done`. Branch: `code/playtest-follow-up-fixes`.
- **P1-LORE-STALKER-QUEST** — [LORE] Zeelaah offers The Stalker on the Cliff after the den quest. Status: `done`. Branch: `code/playtest-follow-up-fixes`.
- **P1-CODE-ZEELAAH** — [CODE] Rename the Safe Haven quest NPC label to Zeelaah. Status: `done`. Branch: `code/playtest-follow-up-fixes`.
- **P1-CODE-CAMPFIRE-MODEL** — [CODE] Show a campfire model at Safe Haven. Status: `done`. Branch: `code/playtest-follow-up-fixes`.
- **P1-CODE-AUDIO** — [CODE] Audio buses, AudioManager autoload, Zone 1 ambience, combat and UI SFX, and pause-menu volume sliders. Status: `done`. Branch: `code/audio-and-sfx`.
- **P1-CODE-PLAYTEST-CONTROLS** — [CODE] A/D turn, left-mouse strafe, Tab targeting, longer click select, strawberry plants, a readable campfire, a faster Cliff Stalker, and nameplates above models. Status: `done`. Branch: `code/playtest-controls-and-visuals`.
- **P1-CODE-PROGRESS-SAVES** — [CODE] Wolf and Cliff Stalker pathing, leveling to 50, Nature's Strike, Moldy Leather armor, and named character saves. Status: `done`. Branch: `code/playtest-progress-and-saves`.

## Phase 2 — Zone 1 exits

- **P2-CODE-PORTALS** — [CODE] Three locked portals: Low Lands (southeast), Goblin Camp (southwest edge), and Lake (northeast). No destination loaded. Status: `todo`. Branch: `code/locked-portals`.
- **P2-CODE-ZONE-TRANSITIONS** — [CODE] GameState persistence, ZonePortal travel, and a Low Lands stub linked from the Zone 1 southeast portal. Status: `done`. Branch: `code/zone-transitions`.
- **P2-CODE-LOWLANDS-MAP** — [CODE] Low Lands 500 m map, Zone 2 data and quests, Snare Trap on slot 6, gathering, cow herding, and outpost services. Status: `done`. Branch: `code/zone2-lowlands-map`.
- **P2-CODE-VENDOR** — [CODE] Wagon Vendor inventory. Status: `done`. Branch: `code/zone1-rpg-loop`.
- **P2-DATA-ITEMS** — [DATA] Item catalog: spears, Traveler's Cloak, Health Potion price, and pelts. Status: `done`. Branch: `data/item-catalog`.
- **P2-DATA-STOCK** — [DATA] How many Health Potions and Traveler's Cloaks the wagon carries. Starting copper is 0. The Health Potion price is 10 copper in `data/items.json`. Status: `todo`. Branch: `data/potion-stock`.
- **P2-LORE-PORTALS** — [LORE] Portal tease lines. Status: `todo`. Branch: `lore/portal-tease`.
- **P2-REVIEW-SLICE** — [REVIEW] Zone 1 vertical-slice pass. Status: `todo`. Branch: `review/vertical-slice`.
