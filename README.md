# Hunt Everything

A Roblox creature-hunting adventure built with modular Luau.

Core loop: Explore → Hunt → Defeat → Capture → Collect → Earn → Upgrade → Explore further.

## Repository status

The first Roblox Studio source export is now present alongside the design documentation. The root-level Luau files are a source archive, not yet a verified Rojo project or verified Roblox Explorer hierarchy. Do not assume their root placement is their intended Studio placement.

See docs/REPOSITORY_AUDIT.md before moving or importing scripts.

## Design pillars

- Active creature hunting is the main activity; passive income supports rather than replaces gameplay.
- Creatures have distinctive silhouettes, models, behaviors, animations, personalities, habitats, and rewards.
- Capture combines weakening, capture equipment, and a short skill challenge.
- Personal habitats are expandable, customizable, and interactive.
- Progression offers meaningful choices through combat, capture, habitat, and exploration upgrades.
- Multiplayer supports cooperative hunts, bosses, and social habitat visits.
- The visual target is handcrafted, polished stylized 3D fantasy.

## Repository layout

- Root Luau files: exported source files awaiting verified placement.
- docs/GAME_DESIGN.md: game design document.
- docs/DEVELOPMENT_ROADMAP.md: six-milestone roadmap.
- docs/REPOSITORY_AUDIT.md: source inventory, inferred dependencies, and integration cautions.
- AGENTS.md: AI coding-agent instructions.
- DEVELOPMENT_LOG.md: evidence-based progress record.

Use Roblox Studio for actual engine integration and playtesting. External editors can author and review Luau, but Roblox services, replication, physics, UI, input, DataStores, and gameplay behavior must be validated in Studio.

Do not commit secrets, API keys, player data, or private credentials.
