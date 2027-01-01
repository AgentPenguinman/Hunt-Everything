# Hunt Everything — Complete Static Repository Audit

Audit date: 2027-01-01
Audited branch: `kodo-prep`
Scope: every tracked Luau source file, repository documentation, source tree, module paths, and design-to-code coverage.
Method: full-file static source review through the GitHub repository. This is not a Roblox Studio runtime certification.

## Executive verdict

**The repository is an early prototype/source archive, not yet a boot-verified playable vertical slice.** It has useful foundations for profile persistence, combat input, basic creature encounters, capture timing, and habitat display. The core loop is not yet reliably integrated, and most of the finalized design is not implemented.

No gameplay Luau source was changed as part of this audit. The `main` branch remains untouched. Findings below distinguish confirmed source facts from live-place questions that cannot be answered from this repository.

## Repository inventory

Tracked root source files:
- Gameplay/services: `init.luau`, `Server.server.luau`, `Client.client.luau`, `Combat.luau`, `CaptureInput.luau`, `CaptureService.luau`, `EncounterShell.luau`, `HabitatService.luau`, `Bootstrap.legacy.luau`.
- Data/persistence: `Creatures.luau`, `Items.luau`, `Regions.luau`, `GameTypes.luau`, `ProfileSchema.luau`, `ProfileService.luau`, `ProfileRepository.luau`.
- Scene-generation helpers: `SG.luau` (3,506 lines) and `DP.luau` (823 lines).
- Two GLTF exports: `Export.gltf` and `Export1.gltf`, identical 166-byte files with empty scene/node arrays.
- Documentation and agent guidance: README, AGENTS, development log, game design, roadmap, and prior audits.

No Rojo project mapping, Roblox place file, automated test suite, or CI workflow is present in the tracked tree. The root-level layout therefore does not establish the intended Roblox Explorer hierarchy.

## P0 — Boot and integration blockers

### 1. No single complete startup path is demonstrated

- `Server.server.luau` and `Client.client.luau` each contain only `require(script.Parent).Start()`.
- `init.luau` requires child modules `Combat` and `CaptureInput`, creates player InputContexts, and binds `module.Simulate` through `RunService:BindToSimulation`.
- `init.luau` does not start `ProfileService`, `EncounterShell`, `HabitatService`, or `CaptureService`.
- `Bootstrap.legacy.luau` starts those four services, but no tracked source invokes it.
- The repository does not prove that the wrappers' `script.Parent` is the intended `init` ModuleScript. That depends on the missing Studio hierarchy/project mapping.
- Even if the legacy bootstrap is invoked, it does not itself start the `init` input/combat module. A valid live place may contain extra startup scripts, but none are in this export.

**Required resolution:** inspect the live Explorer hierarchy, establish exactly one server bootstrap and one client input bootstrap, and test the complete startup in Studio. Do not blindly move scripts based only on the proposed hierarchy.

### 2. Fixed simulation is a place-setting prerequisite

`init.luau` calls `RunService:BindToSimulation`. Roblox documents that this method is available only when `Workspace.UseFixedSimulation` is enabled. No tracked source sets or verifies the property. The live place setting is unknown. If disabled, the input/combat entry point errors at startup.

### 3. Required world folders and creature templates are absent from the source archive

The code expects:
- `Workspace.Regions.VerdantReach.ClueVolumes`
- `Workspace.HuntCreatures` (EncounterShell creates this folder if missing)
- `Workspace.PlayerHabitats` (HabitatService creates this folder if missing)
- `ServerStorage.HuntAssets`, containing a Model with a valid `PrimaryPart` for every creature that can spawn or be displayed.

No usable creature model assets are tracked. The two GLTF files are identical and empty. EncounterShell waits for `HuntAssets` and asserts a valid model/PrimaryPart; HabitatService cannot display a creature without one.

## P1 — Confirmed gameplay defects and limitations

### 4. Creature definitions, region roster, and encounter prompts disagree

`Creatures.luau` defines four species: Mossling, Pebbleback, Bramblejaw, and Cinderkit.
`Regions.luau` lists only Mossling, Bramblejaw, and Cinderkit in Verdant Reach. Pebbleback has no encounter prompt or region membership in the current code.
`EncounterShell.luau` creates prompts only for Mossling, Bramblejaw, and Cinderkit.
The finalized design names Emberkit, not Cinderkit, and calls for ten initial species. This is a naming/content mismatch to resolve deliberately, not by silently renaming saved IDs.

### 5. Creature AI and combat are generic

`BehaviorId` and `AttackStyle` values exist in definitions, but the current Combat loop does not dispatch on them. It runs one generic Idle → Telegraph → Recover loop for every active creature.
EncounterShell assigns `Weakness = "HeavyImpact"` to every spawned creature, ignoring each definition's Weaknesses and Resistances.
Pebbleback's SideStrike weakness and frontal-light resistance, and the other declared resistance data, are not evaluated by combat.
No navigation, pursuit, pathfinding, attack hitbox, line-of-sight check, species-specific attack pattern, or creature animation system is implemented.
The creature telegraph is a server state/timer; there is no corresponding visible telegraph effect in the checked-in client source.

### 6. Combat is an input/damage prototype

Implemented:
- light and heavy input edges;
- fixed damage values and cooldowns;
- stamina consumption for heavy attacks and dodges;
- dodge impulse and a short dodge window;
- blocking mitigation;
- generic creature telegraph/recovery timing;
- custom HuntHealth attribute and death handoff to Humanoid.Health.

Gaps/risks:
- EquippedWeapon is stored but does not affect damage, moves, reach, or stats.
- Combat uses fixed 24/40 damage constants; no weapon data is consumed.
- Attack damage is applied immediately on input; no attack windup, hitbox, animation timing, facing check, or hit feedback.
- Any active or weakened creature within 14 studs can be hit; no target lock or directional validation.
- Creature attacks select the nearest player in 18 studs and only apply damage if still within 10 studs at impact. There is no line-of-sight or target-validity/health check before selecting.
- Blocking is a simple percentage reduction; no block timing, guard break, or stamina-exhaustion feedback.
- HuntHealth is separate from Humanoid.Health. Only custom HuntHealth depletion kills the Humanoid; other sources of Humanoid damage are not mirrored back into HuntHealth.
- No health/stamina HUD, damage feedback, combat animation, hit reaction, or recovery presentation is present in tracked client code.
- Other players can still damage a creature while it is locked in a capture session. A locked weakened target can be defeated or otherwise have its state changed before the capture resolves.

### 7. Capture is a server-timed two-press prototype

The current sequence is:
1. Press Capture when near a weakened creature.
2. Server locks it and sends a target timestamp/window to the client.
3. Press Capture again; server compares server time to target time.
4. On success, consume a BasicCapsule, add the creature to collection, grant rewards, attempt habitat placement, and destroy the encounter model.

Missing from the intended hybrid design:
- no visible capsule throw/projectile or activation sequence;
- no checked-in client capture UI/listener for CaptureRemote messages;
- no device tiers beyond BasicCapsule;
- no variant roll or capture modifiers beyond a timing window;
- no distinct creature resistance/capture behavior;
- no animation, sound, or success/failure presentation code in the tracked client source.

Correctness and exploit-resistance concerns:
- The generated session Nonce is sent to the client but never returned or validated. It currently provides no replay/session-binding protection.
- The target timestamp is disclosed to the client. A scripted client can time the second press automatically; the server verifies timing but cannot establish human interaction.
- The server rate limit is 0.16 seconds, which limits spam frequency but does not prevent timed automation.
- Capsule consumption happens before AddOwnedCreature. If the collection is already at its 200-creature cap, the capsule is consumed but the creature is not awarded.
- The result of HabitatService.PlaceCapturedCreature is ignored. Collection ownership can succeed while display placement fails (for example, plot/slot capacity or missing model); the success message does not explain the display failure.
- Capture is not an atomic transaction across capsule consumption, collection insertion, rewards, and display placement. The order and failure behavior need to be designed explicitly.
- The capture lock prevents a second capturer from claiming the same creature, but Combat does not respect that lock.

### 8. Encounter spawning is a small shared-world test harness

- Three fixed clue prompts and fixed coordinates are authored in EncounterShell.
- Only one active sighting per species is allowed globally through the activeSightings table, not one per player.
- The first player to trigger a clue can spawn the shared creature; other players may compete for it.
- No natural spawn director, spawn population management, time/weather/event conditions, rare encounter clues, variants, or multi-region logic exists.
- Prompt activation checks profile readiness and approximate player distance, which is good, but the encounter is not integrated with a full exploration system.
- Spawned models require PrimaryPart and a matching HuntAssets template.

### 9. Habitat is a four-player/four-slot display prototype

- There are four hard-coded plot positions total, not four per player.
- Each plot has four hard-coded display slots. The current display capacity is therefore four creatures per player and four players with plots at once.
- No plot expansion, saved layout/slot assignment, customization, themes, decorations, synergy, creature care, income, offline income, visitor permissions, or social visits.
- restoreOwned attempts to place every owned creature, but only four slots can be filled; later records remain in the collection but are not displayed.
- PlaceCapturedCreature failure is ignored by CaptureService.
- Display models anchor only PrimaryPart; other parts are left unanchored. This relies on each asset being assembled/welded correctly. For static habitat displays, anchor all required parts or validate assembly/weld constraints in Studio.

### 10. Economy and progression are largely data placeholders

Items catalog:
- 1 weapon: TrailBlade (no combat stats or price);
- 1 capture device: BasicCapsule (no tier stats or price);
- 4 materials: FernLeaf, RiverStone, ThornScale, Emberglass.

No shop, purchase service, pricing, crafting, equipment progression, upgrade trees, habitat income, passive/offline income, leaderboard service, or rebirth implementation is present.
Profile fields include Crowns, WardenRank, Ascension, Insight, inventory, collection, journal, and stats, but stored fields alone do not implement their gameplay.

### 11. Multiplayer reward rules are not the intended cooperative model

Combat rewards are granted to the player identified by LastHitUserId (the most recent hitter), not damage contribution or party participation.
Capture rewards go to the player who completes the capture.
There is no party/group system, cooperative boss encounter, contribution ledger, shared rewards, trading, or habitat visiting flow.

## P1 — Persistence and data integrity

### Strengths verified in source

- ProfileSchema has defaults, bounds checks, allowed-item filtering, creature ID validation, duplicate InstanceId filtering, variant validation, and schema version 2.
- ProfileRepository uses UpdateAsync and a per-user SessionId/lease; it retries Acquire and Save up to six times.
- Normal autosaves run every 60 seconds; the repository lease is 120 seconds, so successful autosaves renew the lease.
- PlayerRemoving attempts a release save.
- BindToClose attempts release saves and waits up to 25 seconds.
- Studio uses an explicit in-memory session-only adapter and warns that it is not persistent across Studio sessions.

### Confirmed persistence risks

1. **Failed PlayerRemoving save discards the in-memory profile.** PlayerRemoving calls saveProfile(player, true), then clears profiles[player] regardless of save success. If all repository retries fail, unsaved changes are lost from that server's memory. The old lease may remain active until expiry.
2. **Mutations do not reject a released session.** Grant/spend/consume/collection methods check only that profiles[player] exists; they do not reject session.Released. A late call after release can mutate memory after the final save.
3. **Concurrent save waiters do not re-check Released after waiting.** saveProfile checks Released before waiting on session.Saving, then proceeds after the wait without checking again. A waiting autosave can attempt another save after a release has completed, producing a lease-lost failure.
4. **Dirty is recorded but not used to skip autosaves.** Every loaded profile is saved every 60 seconds even if unchanged, increasing DataStore request volume.
5. **Normalization silently discards invalid records and caps owned creatures at 200.** Unknown creature IDs, malformed records, and duplicate IDs are skipped. Entries after the first 200 are not processed. There is no recovery log or player-visible warning for discarded records.
6. **Migration strategy is narrow.** Version 2 handles BasicCapsule defaults and Fernkip-to-Mossling journal migration. Future changes need explicit migrations and backup/recovery policy.
7. **Profile load has no top-level exception guard.** loadPlayer calls repository.Acquire and schema.Normalize without a surrounding pcall. Expected repository errors are handled internally, but an unexpected thrown error can leave loading[player] set and prevent a clean retry/PlayerAdded load flow.
8. **No explicit profile-release recovery queue exists.** Failed release is logged but not retried by a durable server shutdown queue or retained session manager.

### Important non-finding / correction

The Save method's release success condition is permissive for any table result, but the lease-mismatch transform returns nil. Roblox documents that an UpdateAsync callback returning nil cancels the write and returns no updated value. Therefore, the current code does **not** demonstrate the previously suspected false-success-on-lease-loss behavior. The confirmed loss risk is PlayerRemoving clearing the in-memory profile after a failed save, not a proven false success in UpdateAsync.

## P2 — Scene-generation support files

- `SG.luau` is a 3,506-line procedural scene-generation runtime with geometry, terrain, roads, lighting, effects, placement, procedural generators, and helper APIs.
- `DP.luau` is an 823-line decal/texture helper with SVG decal support and face/wrap operations.
- These are not required by the tracked combat, capture, profile, encounter, or habitat modules. No tracked source file references them directly.
- They appear to be general scene/asset authoring infrastructure rather than integrated Hunt Everything gameplay. Preserve them until their source, license/provenance, intended place integration, and live dependencies are understood.
- Their presence does not substitute for finished creature models, animations, or environment assets.

## Data contract and design mismatches

- GameTypes defines general CreatureDefinition fields but does not describe the full runtime definition fields (health, capture threshold, attack timings, reward fields, capture window).
- Creature definitions include behavior/weakness/resistance metadata that the runtime does not consume.
- The data catalog has no pricing/stat fields required by the planned economy and equipment.
- Profile schema has Ascension but no defined rebirth reset/preserve implementation.
- No habitat ownership/layout data exists in the profile schema.
- No leaderboard ordered-data store or stat publication exists.
- The initial planned names and roster do not fully match the current code; avoid changing IDs without a schema migration.

## Recommended implementation order

### Phase 0 — Make the project boot reliably
1. Obtain/inspect the live Studio Explorer hierarchy and actual startup scripts.
2. Establish a single server bootstrap and a separate client input startup path.
3. Confirm `Workspace.UseFixedSimulation` and prediction configuration.
4. Confirm all required world folders and asset templates.
5. Create a reproducible project mapping (Rojo or documented manual import) after the real hierarchy is known.
6. Run Studio startup tests and fix all missing-module/API errors.

### Phase 1 — Make the hunting/capture vertical slice coherent
1. Resolve the creature roster/ID mismatch and region membership.
2. Complete weapon integration and authoritative combat validation.
3. Implement creature movement, distinct behavior/attack state machines, hitboxes, telegraph visuals, and animation.
4. Prevent other players from invalidating a locked capture target.
5. Implement capsule throw/activation and a client challenge UI.
6. Make capsule consumption, collection insertion, and rewards safe against capacity/failure; surface habitat placement errors.
7. Validate models, rigging, PrimaryParts, welds, and collision settings.

### Phase 2 — Habitat and economy
1. Replace four fixed slots with expandable, player-owned plots and persistent layout.
2. Implement server-authoritative income, synergy, and capped offline accrual.
3. Implement shop, item prices/stats, equipment tiers, crafting, and upgrade branches.

### Phase 3 — Progression and world content
1. Define and implement rebirth/Ascension reset and preservation rules.
2. Expand to the approved ten-creature roster with distinct assets and behavior.
3. Add spawn director, clue conditions, variants, rare encounters, and further regions.

### Phase 4 — Multiplayer and release quality
1. Parties, cooperative hunts/bosses, contribution-based rewards, and safe social features.
2. Leaderboards and server-side anti-exploit validation.
3. DataStore failure, lease contention, migration, and shutdown tests.
4. Mobile/desktop UI, performance profiling, animation/VFX/audio, and visual polish.

## Runtime verification still required

This static audit cannot verify:
- the actual live Explorer hierarchy or extra untracked scripts;
- whether fixed simulation and server-authority settings are enabled;
- whether Roblox API calls behave correctly in the target place/version;
- Luau typecheck, runtime startup, replication, physics, or rollback behavior;
- DataStore API availability, throttling, multi-server lease contention, and shutdown reliability;
- actual creature model rigging, PrimaryPart, welds, animation, or visual quality;
- mobile/desktop controls, UI, multiplayer fairness, and exploit resistance.

**Audit status:** repository source review complete. Runtime/integration validation remains blocked on the live Roblox Studio place and playtest access.
