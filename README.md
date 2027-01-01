# Hunt Everything

A Roblox creature-hunting adventure built with modular Luau.

## Core gameplay loop

**Explore → Hunt → Defeat → Capture → Collect → Earn → Upgrade → Explore further.**

Players discover distinctive creatures, fight and weaken them, capture them through a hybrid capture mechanic, assign them to personal habitats, and use habitat income to support further active exploration and hunting.

## Design pillars

- Active creature hunting is the main activity; passive income supports rather than replaces gameplay.
- Creatures have distinct silhouettes, models, behaviors, animations, personalities, habitats, and rewards.
- Capture combines weakening, capture equipment, and a short skill challenge.
- Personal habitats are expandable, customizable, and interactive.
- Progression offers meaningful choices through combat, capture, habitat, and exploration upgrades.
- Multiplayer supports cooperative hunts, bosses, and social habitat visits.
- The visual target is handcrafted, polished stylized 3D fantasy—not generic procedural or visibly AI-generated filler.

## Repository status

This repository is the source-control home for the Hunt Everything project. It currently contains the design and development foundation. Roblox Studio scripts and assets should be added as they are exported from Studio and reviewed.

## Documentation

- [Game Design Document](docs/GAME_DESIGN.md)
- [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md)
- [AI Agent Instructions](AGENTS.md)
- [Development Log](DEVELOPMENT_LOG.md)

## Development

Use Roblox Studio for actual engine integration and playtesting. Luau files can be authored and reviewed in a separate editor, but Roblox services, replication, physics, UI, and gameplay behavior must be validated in Studio.

Do not commit secrets, API keys, player data, or private credentials.
