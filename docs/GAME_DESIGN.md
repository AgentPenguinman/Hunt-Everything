# Hunt Everything — Game Design Document

## 1. High concept

Hunt Everything is an anime-inspired fantasy multiplayer Roblox creature-hunting adventure. Players explore regions, discover creatures, fight and weaken them, capture them, build collections, and assign captured creatures to personal habitats that generate income.

The core experience is active exploration and hunting. Passive income is a supporting progression system, not the primary gameplay.

## 2. Core loop

**Explore → Hunt → Defeat → Capture → Collect → Earn → Upgrade → Explore further.**

The first ten minutes should teach the loop quickly:
- 0–2 minutes: learn movement and the basic weapon; encounter a creature.
- 2–4 minutes: fight and learn enemy telegraphs.
- 4–5 minutes: attempt a hybrid capture.
- 5–7 minutes: assign the creature to a habitat.
- 7–8 minutes: collect income and buy an initial upgrade.
- 8–10 minutes: explore toward a more challenging encounter.

## 3. Confirmed design decisions

- **Capture:** Hybrid. Weaken the creature, use capture equipment, then complete a short skill challenge.
- **Habitat:** Expandable personal habitat for each player.
- **Rare spawns:** Both natural rare spawns and special condition-based encounters.

## 4. Creatures and collection

Initial target roster:
1. Mossling
2. Pebbleback
3. Emberkit
4. Thornhorn
5. Frostfang
6. Voltwing
7. Magma Brute
8. Moon Stalker
9. Infernal Drake
10. Ancient Warden

Each creature should have a distinct silhouette and model, animation set, combat behavior, habitat preference, personality, capture difficulty, income profile, rewards, and abilities. Avoid simple stat changes on the same model.

### Rarity tiers

Common, Uncommon, Rare, Epic, Legendary, Mythical, Secret, Divine.

### Variants

Shiny, Mutated, Elemental, Corrupted, and Ancient. Rarity and variant are separate properties (for example, a Shiny Legendary).

## 5. Combat

Combat should include:
- light and heavy attacks;
- dodge and a stamina or equivalent resource;
- readable enemy telegraphs and hit reactions;
- critical hits or weak points where appropriate;
- elemental strengths, weaknesses, and status effects;
- distinct creature attack patterns and behaviors.

Combat must feel responsive and readable on desktop and mobile.

## 6. Hybrid capture

1. Fight until the creature reaches a capture threshold.
2. Show clear visual signs that it is weakened.
3. Use or throw a capture device.
4. Start the capture sequence.
5. Complete a brief interactive skill challenge.
6. On success, award the creature and update collection data.

Capture chance and challenge difficulty may consider remaining health, rarity, device quality, upgrades, creature resistance, and player performance. A failed attempt may consume a device or allow slight creature recovery; it should not automatically end the encounter.

Capture equipment tiers: Basic Capsule, Reinforced Capsule, Elemental Capsule, Advanced Capsule, and Master Capsule.

The server validates capture eligibility, challenge result, device consumption, and creature ownership.

## 7. Rare encounters and world events

Rare creatures can appear through:
- natural spawn rules affected by region, location, population, time, and events;
- special conditions, clues, and secrets.

Examples:
- Phantom Stalker: follow unusual tracks.
- Ancient Warden: discover and activate shrines.
- Storm Roc: encounter during a storm.
- Corrupted Beast: investigate a corrupted area.
- Celestial creature: participate in a world event.

Rare encounters should reward exploration and discovery rather than rely exclusively on random rolls.

## 8. Personal habitats and economy

Each player begins with a small habitat and a limited number of creature slots. Players can expand, decorate, rearrange, and specialize their habitat.

Features:
- creature assignment and inspection;
- visible creature activity and interactions;
- habitat expansions and environment themes;
- elemental/environmental synergies;
- optional feeding or care interactions;
- visiting other players' habitats;
- an interactive collection station.

Income concept: **Base income × creature level × habitat modifier × synergy modifier**.

Use server-controlled calculations, reasonable offline-income caps, and meaningful economy sinks. Avoid making repetitive clicking or AFK time the dominant progression strategy.

## 9. Progression and rebirth

Four upgrade branches:
- Combat mastery
- Capture mastery
- Habitat mastery
- Exploration mastery

Branches should offer meaningful active and passive choices, prerequisites, and unlocks—not only endless percentage increases.

Rebirth should reset selected ordinary currency and temporary upgrades while preserving creature collection, discoveries, cosmetics, lifetime statistics, rebirth count, and permanent unlocks. Rebirth grants permanent bonuses, new branches, habitat/equipment options, regions, or challenges. The first rebirth should not require an excessive grind.

## 10. Multiplayer

Planned features:
- shared expeditions and hunting parties;
- cooperative bosses;
- rare spawn and event announcements;
- habitat visits;
- individually calculated cooperative capture rewards;
- optional later trading with anti-scam protections.

## 11. Economy and monetization

Sources: hunting, bosses, challenges, discoveries, events, and habitat income.

Sinks: capture equipment, habitat expansions, upgrades, cosmetics, and special unlocks.

Monetization should prioritize cosmetics and convenience rather than pay-to-win power.

## 12. Technical architecture

- Modular, maintainable Luau.
- Server-authoritative combat, capture, ownership, currency, and rewards.
- Validated RemoteEvents and RemoteFunctions.
- Server-controlled creature spawning and rarity.
- Reliable DataStore persistence, autosaving, failure recovery, and schema versioning.
- OrderedDataStores for leaderboards where appropriate.
- Desktop and mobile controls.
- Performance-conscious replication, effects, models, and UI.

## 13. Prototype scope

The first playable prototype should contain:
- one detailed forest region;
- 8–10 creatures with distinct behaviors;
- one weapon and core combat/dodge mechanics;
- hit reactions and enemy telegraphs;
- hybrid capture;
- Common through Legendary rarity;
- expandable personal habitat and passive income;
- basic upgrade branches;
- persistence;
- basic cooperative play.

## 14. Acceptance criteria

A player can:
- discover and fight distinct creatures;
- understand and respond to creature attack patterns;
- weaken and capture a creature through the hybrid system;
- see the captured creature in their collection;
- assign it to a habitat and earn correctly calculated income;
- expand the habitat and purchase upgrades;
- save and reload progress reliably;
- participate in multiplayer without client-authority exploits.

## 15. Explicit non-goals

Do not allow passive income to replace hunting. Avoid huge empty worlds, repetitive creature reskins, purely luck-based capture, endless percentage-only upgrades, or rebirth that wipes the player's collection.
