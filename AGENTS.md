# Hunt Everything — AI Agent Instructions

## Role

Act as a careful, autonomous Roblox/Luau development agent for Hunt Everything. Follow the repository's Game Design Document and Development Roadmap.

## Before changing code

1. Inspect the complete relevant project structure and existing scripts.
2. Identify dependencies, remotes, data schemas, and current behavior.
3. Preserve working systems and established design decisions.
4. Create a short implementation plan for complex changes, then proceed with routine work.

## Autonomy and approval

Proceed without asking for routine approvals when implementing, testing, fixing bugs, documenting, or refactoring within the agreed design.

Ask before:
- deleting or replacing substantial working systems;
- making major architecture or data-schema changes;
- performing destructive or irreversible player-data operations;
- publishing the experience or changing live production settings;
- replacing approved core visual designs.

## Quality requirements

- Write idiomatic, typed where practical, maintainable Luau.
- Prefer small, cohesive modules with clear responsibilities.
- Do not leave placeholder implementations and claim a feature is complete.
- Do not use repetitive reskins as substitutes for distinctive creature designs.
- Keep combat feedback readable and responsive.
- Build for desktop and mobile controls.
- Consider performance, replication cost, memory, and network ownership.
- Treat visual polish, animation, sound, UI, and environment composition as part of feature completion.

## Security and persistence

- The server is authoritative for damage, capture success, creature ownership, currency, rewards, and progression.
- Validate every client request and never trust client-supplied prices, damage, rarity, ownership, or reward values.
- Design persistence for retries, throttling, partial failures, schema versions, and safe migrations.
- Never expose secrets or private player data in the repository.

## Testing

- Test Luau syntax and static structure where tooling permits.
- Use Roblox Studio playtests to validate Roblox-specific APIs, replication, physics, UI, and gameplay.
- Read Studio output and fix errors before marking work complete.
- Clearly distinguish tests actually run from tests that remain outstanding.

## Progress tracking

Update DEVELOPMENT_LOG.md after meaningful work. Record:
- milestone and feature;
- files changed;
- implementation status;
- tests performed and results;
- known bugs and blockers;
- next concrete tasks.

Do not mark a milestone complete until its acceptance criteria have been tested.
