# Hunt Everything — Implementation Gap Analysis

Audit date: 2027-01-01  
Audited ref: `kodo-prep`  
Method: static review of the repository source and design documents. No Roblox Studio place file or runtime test was available.

## Executive status

**Not ready for a playable milestone.** The repository contains useful foundations for input, combat, capture timing, profile persistence, creature definitions, and habitat display, but the current source graph does not demonstrate that the core services are started. Required creature models are absent, and most of the finalized game design is not implemented.

No gameplay source was changed during this audit. `main` remains the untouched baseline.

## P0 — Resolve before feature work

### 1. Server service startup is not connected in the checked-in source

- `Server.server.luau` is only `require(script.Parent).Start()`.
- `init.luau` starts the `Combat` and `CaptureInput` groups and binds `module.Simulate`.
- `init.luau` does **not** start `ProfileService`, `EncounterShell`, `HabitatService`, or `CaptureService`.
- `Bootstrap.legacy.luau` contains calls to start those services, but no other checked-in source file requires or invokes it.

Unless the live Studio place contains an additional startup Script not included in this export, player data, encounters, habitats, and capture will never initialize. Confirm the actual Explorer tree and startup scripts before changing the entry points.

### 2. Fixed simulation is an unverified runtime prerequisite

`init.luau` calls `RunService:BindToSimulation()`. Roblox documents that this binding is only available when `Workspace.UseFixedSimulation` is enabled. No checked-in source sets that property, and the repository contains no place file from which to verify the place setting. Confirm it in Studio before treating the input/combat loop as runnable. See [RunService documentation](https://create.roblox.com/docs/reference/engine/classes/RunService).

### 3. Required creature model assets are missing

`EncounterShell` and `HabitatService` require `ServerStorage.HuntAssets` to contain a Model for every referenced creature, with a valid `PrimaryPart`. The repository has no verified creature model assets. The two GLTF exports are identical 166-byte files with empty scene/node arrays; they are not usable models.

Do not create empty models and mark the asset requirement complete. Recover or author real models, verify rigging/PrimaryParts, and test them in Studio.

## P1 — Core implementation defects and gaps

### 4. Roblox hierarchy is not represented by the flat export

The modules rely on these exact paths:

- `ReplicatedStorage.HuntEverything.Shared.Definitions`: `Creatures`, `Items`, `Regions`.
- `ReplicatedStorage.HuntEverything.Shared.Types`: `GameTypes`, `ProfileSchema`.
- `ServerScriptService.HuntEverything.Services.PlayerDataService.ProfileService`.
- `ServerScriptService.HuntEverything.Services.HabitatService` and `CaptureService`.
- `ServerScriptService.HuntEverything.Services.CreatureService.EncounterShell`.
- `ServerScriptService.HuntEverything.Persistence.ProfileRepository`.

The root files are a source archive, not a Rojo project. No `.project.json`, place file, or confirmed Explorer mapping is present.

### 5. Creature and region content is only a small slice

- Four definitions exist: Mossling, Pebbleback, Bramblejaw, and Cinderkit.
- Verdant Reach lists Mossling, Bramblejaw, and Cinderkit; Pebbleback is defined but is not listed in the region or given an encounter prompt.
- The GDD calls for ten initial species and names Emberkit; the code currently uses Cinderkit.
- Only one region exists.
- `BehaviorId`, `AttackStyle`, `Weaknesses`, and `Resistances` are defined, but the combat loop does not implement species-specific behavior or attacks. `EncounterShell` currently assigns the same `HeavyImpact` weakness to every spawned creature.

### 6. Combat is a foundation, not the intended combat system

Implemented foundations include light/heavy attack inputs, cooldowns, stamina, dodge impulse, blocking mitigation, creature health, and a server-side telegraph/recovery state loop.

Missing or incomplete:
- no creature navigation or pursuit;
- no unique behavior state machines despite per-species BehaviorId values;
- no distinct attack patterns despite AttackStyle values;
- no actual weakness/resistance resolution from the definitions;
- no visible telegraph, hit-reaction, attack, or dodge animation system in the checked-in client source;
- no authored combat HUD or feedback;
- no weapon-specific stats or equipped-weapon effect (damage is fixed constants);
- no tested line-of-sight or attack-facing validation.

Creature attacks select the nearest player and use a generic distance check. The current implementation should not be described as having distinct creature AI.

### 7. Capture is a timing prototype, not the complete hybrid flow

The current server flow detects a weakened creature and uses a first button press to start a timed challenge and a second press to submit timing. It does not implement a visible capsule throw/projectile or a client challenge interface in the checked-in source.

The server creates and fires `CaptureRemote` messages, but no checked-in client code listens for `OnClientEvent`. The generated `Nonce` is sent but is not validated or used by the input submission path. Only BasicCapsule is supported; successful captures always use variant `None`.

A correctness issue: the service consumes a capsule before attempting `AddOwnedCreature`. If the collection is full (200 entries), the creature is not added but the capsule has already been consumed. Validate collection capacity before consuming or make the capture award a single controlled transaction.

The result of `PlaceCapturedCreature` is ignored. A creature can be successfully added to the collection even when no habitat display can be placed; the user-facing failure is not surfaced.

### 8. Habitat is a four-by-four display prototype

- Four fixed plot positions exist globally.
- Each plot has four fixed display slots.
- There is no expansion, decoration, environment theme, rearrangement, synergy, income calculation, offline income, visiting, or persisted habitat assignment.
- Restoration attempts to display all owned creatures, but only four can be placed per player with the current slot table.
- Models must exist in `ServerStorage.HuntAssets`.

### 9. Progression and economy systems are mostly absent

Profile data contains Crowns, WardenRank, Ascension, Insight, inventory, collection, journal, and basic statistics. ProfileService has grant/spend helpers. The repository does not implement a shop, purchase flow, upgrade trees, rebirth rules, passive habitat income, offline-income caps, or leaderboard services.

The item catalog currently has one weapon (TrailBlade), one capture device (BasicCapsule), and four materials. It has no item prices, upgrade costs, weapon stats, or equipment progression.

### 10. Multiplayer systems are not implemented to the GDD standard

There is no party/hunt-group system, cooperative boss system, shared contribution/reward distribution, trading, or social habitat visit flow. Combat defeat rewards go to the last player recorded as hitting the creature; capture rewards go to the capturing player. This is not yet a cooperative reward model.

## P1 — Persistence risks

### Strengths

- Versioned profile schema with defaults and normalization.
- DataStore writes use `UpdateAsync` and a per-profile session lease.
- Repository retries acquisition and saves up to six times.
- ProfileService autosaves every 60 seconds, saves on PlayerRemoving, and registers BindToClose with a 25-second wait.
- Studio explicitly uses a session-only adapter and warns that it is not persistent.

### Risks to address

1. **PlayerRemoving discards the in-memory profile even if the release save fails.** The code calls `saveProfile(player, true)`, then clears `profiles[player]` regardless of the return value. If all retries fail, unsaved changes are lost and the old lease may remain active until expiry.
2. **Mutations do not reject released sessions.** Public mutation methods check whether a profile exists but do not check `session.Released`; late gameplay calls during removal can mutate a profile after its release save.
3. **Save waiters do not re-check release state after waiting.** `saveProfile` checks `Released` before waiting for another save, but not again after the wait. A waiting autosave can attempt another save after a concurrent release.
4. **Autosave ignores Dirty.** Every loaded profile is saved every 60 seconds, even if unchanged. This is unnecessary DataStore traffic.
5. **Normalization silently discards invalid/duplicate/unknown creature records and truncates beyond 200.** This matches the current service cap but can silently discard data if older profiles exceed the cap or become incompatible.
6. **Migrations are narrow.** The schema currently has a v2 migration for BasicCapsule defaults and Fernkip-to-Mossling journal migration; future schema changes need an explicit migration strategy and recovery logging.

The `UpdateAsync` lease pattern is a good starting point. Do not replace it with `SetAsync`. Validate release behavior with a controlled multi-server test before changing the repository logic.

## P2 — Scene-generation files

`SG.luau` is a large scene-generation runtime (3,506 lines); `DP.luau` is a decal/geometry helper. They are not required by the current combat, capture, profile, or habitat modules. SG includes generator support that expects a `ReplicatedStorage.SceneGeneration.SG` module and scene object modules such as `Objects.Stall`. Preserve both files until their relationship to the live Studio scene and asset workflow is confirmed.

## Recommended integration hierarchy

This is a proposed target, not a statement about the current live place:

```
ReplicatedStorage
└── HuntEverything
    └── Shared
        ├── Definitions
        │   ├── Creatures
        │   ├── Items
        │   └── Regions
        ├── Types
        │   ├── GameTypes
        │   └── ProfileSchema
        └── Gameplay (ModuleScript named init)
            ├── Combat
            └── CaptureInput

ServerScriptService
└── HuntEverything
    ├── Bootstrap.server (Script; explicitly starts server services)
    ├── Services
    │   ├── PlayerDataService
    │   │   └── ProfileService
    │   ├── CreatureService
    │   │   └── EncounterShell
    │   ├── HabitatService
    │   └── CaptureService
    └── Persistence
        └── ProfileRepository

StarterPlayer
└── StarterPlayerScripts
    └── Gameplay.client (LocalScript; starts shared predicted input module)

ServerStorage
└── HuntAssets
    ├── Mossling (Model with PrimaryPart)
    ├── Pebbleback
    ├── Bramblejaw
    └── Cinderkit

Workspace
└── Regions
    └── VerdantReach
        └── ClueVolumes
```

Before adopting this layout, inspect the live Explorer tree and preserve any existing scene content. The bootstrap should start ProfileService before services that depend on profiles, then start encounter, habitat, and capture services exactly once.

## Prioritized implementation plan

### Phase 0 — Make the project boot reliably
1. Compare the real Studio Explorer tree with the path map.
2. Identify actual server/client entry scripts and whether `Bootstrap.legacy` is currently invoked.
3. Verify `Workspace.UseFixedSimulation` and prediction settings.
4. Recover/verify all required creature models and the Verdant Reach scene folders.
5. Establish a reproducible project mapping (Rojo or documented manual hierarchy) only after the live tree is understood.
6. Run a Studio startup test and clear all missing-module/runtime errors.

### Phase 1 — Finish the vertical-slice hunting loop
1. Complete player health/stamina/combat feedback and weapon integration.
2. Implement creature movement, targeting, unique behavior, attacks, telegraph visuals, hit reactions, and animation.
3. Implement the actual hybrid capture UI and device throw/activation sequence.
4. Make capture ownership, device consumption, and rewards safe against partial failure.
5. Verify collection persistence and visible habitat placement.

### Phase 2 — Complete habitat and economy
1. Expandable player-owned plots and persistent assignment/layout.
2. Server-calculated creature income, synergy, and offline cap.
3. Shop, equipment progression, and meaningful upgrade branches.

### Phase 3 — Complete progression and world content
1. Rebirth with explicit preserve/reset rules.
2. Full ten-creature starting roster and distinct assets/behaviors.
3. Natural spawns, condition-based encounters, rare variants, and additional regions.

### Phase 4 — Multiplayer and release quality
1. Parties, cooperative hunts/bosses, contribution-based rewards, and safe social systems.
2. Leaderboards, anti-exploit tests, DataStore failure tests, and regression tests.
3. Mobile/desktop UI, performance profiling, animation/VFX/audio, and visual polish.

## Test status and acceptance gate

Not performed in this audit:
- Luau compiler/typecheck/linter;
- Roblox Studio startup or playtest;
- live DataStore or multi-server lease test;
- mobile/desktop input test;
- creature model/rig/animation validation;
- multiplayer or exploit testing.

No milestone should be marked complete until its acceptance criteria are demonstrated in Studio and the test evidence is recorded in `DEVELOPMENT_LOG.md`.
