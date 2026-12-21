# Agent rules

This repository is a Godot 4 RPG. GDScript lives in `src/`. Follow these rules on every change.

## Data-driven design

Never hardcode stats, prices, cooldowns, ranges, heal amounts, or enemy numbers in scripts or scenes. Load them from `/data/`.

- Enemy rows live in `data/enemies.csv`.
- Skills live in `data/skills.json`. `resource_cost` is stamina.
- Item stats, prices, and vendor flags live in `data/items.json`. `value_copper` is the price.
- Quest objectives, rewards, and spoken lines live in `data/quests.json`. Do not hardcode them.
- Locomotion and camera numbers live in `data/player.json`.
- Zone blockout volumes and the player spawn live in `data/zones/`.
- If a number is missing from data, add it to data. Do not invent a literal in code "for now."

## Zones stay separate from core systems

Core systems are zone-agnostic: movement, camera, combat, inventory, interaction, and save. They live under `src/` and do not special-case a zone.

A zone is content: its scene, encounters, shade volumes, portals, and rows in `/data/`. A zone does not fork core code. New zone behavior that is really a new system belongs in core, with the zone supplying data.

## Branch per ticket

Do new work on a branch named `<tag>/<short-name>`.

The tag is one of `code`, `data`, `lore`, or `review`, matching the ticket tag in `docs/TASKS.md`. Examples: `code/third-person-controller`, `data/encounter-counts`, `lore/first-quest`, `review/zone-1-layout`.

The initial commit stays on `main`. Do not pile unrelated tickets onto one branch.

## Keep task status current

When a ticket moves between `todo`, `doing`, and `done`, update that ticket in `docs/TASKS.md` in the same change. Do not leave the board behind the branch.
