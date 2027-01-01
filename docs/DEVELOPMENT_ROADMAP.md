# Hunt Everything — Development Roadmap

Milestones should be completed in order where dependencies require it. Each milestone needs an implementation review and actual test evidence before being marked complete.

## Milestone 1 — Core hunting and combat

- Establish project structure and shared configuration.
- Build the first forest region and creature spawn points.
- Implement creature state machines, navigation, target selection, and unique behaviors.
- Implement player weapon, light/heavy attacks, dodge, stamina, damage, hit reactions, and telegraphs.
- Establish server-authoritative combat and validated remotes.

**Exit criteria:** Players can reliably find, fight, and defeat multiple distinct creatures; combat is responsive; server validation is tested.

## Milestone 2 — Capture and collection

- Implement capture thresholds and weakened states.
- Add capture devices and equipment tiers.
- Implement the interactive capture challenge.
- Add rarity and variant data.
- Add collection inventory and ownership persistence.
- Validate all capture outcomes on the server.

**Exit criteria:** Players can complete successful and failed capture attempts without duplication or ownership exploits; collection persists.

## Milestone 3 — Habitats and economy

- Build personal habitat instances or safely isolated player spaces.
- Add creature assignment, display, and interactions.
- Implement income calculations, environmental synergies, and collection station.
- Add habitat expansion, decoration hooks, and offline-income caps.
- Persist habitat state and economy safely.

**Exit criteria:** Players can assign, view, rearrange, and expand habitats; income is server-calculated and persists correctly.

## Milestone 4 — Progression and rebirth

- Implement combat, capture, habitat, and exploration upgrade branches.
- Add meaningful prerequisites and unlocks.
- Implement rebirth with explicit preserve/reset rules.
- Balance early progression and first rebirth.

**Exit criteria:** Upgrade and rebirth choices work, persist, and do not erase protected collection data.

## Milestone 5 — World expansion and rare encounters

- Add additional regions with distinct visual identity and creature ecology.
- Implement natural rare spawns and special condition-based encounters.
- Add clues, secrets, bosses, events, and creature variants/abilities.
- Tune progression gates and rewards.

**Exit criteria:** Regions and rare encounters are discoverable, reliable, performant, and reward exploration.

## Milestone 6 — Multiplayer, polish, and release readiness

- Add cooperative hunts, bosses, parties, and social habitat visits.
- Add leaderboards and server-safe rewards.
- Polish UI, animation, effects, lighting, environment composition, sound, and feedback.
- Optimize desktop and mobile performance and controls.
- Conduct persistence, exploit, regression, and multiplayer testing.
- Prepare release checklist and known-limitations report.

**Exit criteria:** Core features work together in multiplayer; critical bugs are fixed; performance and usability are tested; release readiness is documented.

## Continuous quality gates

For every milestone:
- preserve working systems;
- update DEVELOPMENT_LOG.md;
- test in Roblox Studio when engine behavior is involved;
- distinguish completed work from untested work;
- record bugs and blockers;
- do not use placeholder assets as final content;
- profile performance on representative devices.
