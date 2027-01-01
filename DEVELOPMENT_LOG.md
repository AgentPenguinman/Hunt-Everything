# Development Log

## Current status

- Game design: documented in docs/GAME_DESIGN.md.
- Roadmap: documented in docs/DEVELOPMENT_ROADMAP.md.
- Initial Roblox Studio source export: present in the repository root.
- Source-to-Explorer mapping: inferred and documented; not confirmed against the live Studio place.
- Runtime validation: not yet performed from this repository snapshot.
- Milestone 1: combat, encounter, and capture source exists; completion is not claimed.

## 2027-01-01 — Initial source export audit and Kodo preparation

- Created the kodo-prep branch to preserve main.
- Confirmed the repository contains Luau source files, two documentation files, agent instructions, a development log, and two 166-byte GLTF files.
- The two GLTF files have identical content and empty scene/node arrays; they are not verified creature models.
- Updated README and this log to reflect the exported source files.
- Added docs/REPOSITORY_AUDIT.md with source inventory, inferred hierarchy, dependencies, and import cautions.
- No gameplay Luau files were moved, rewritten, or deleted.
- No Roblox Studio playtest or Luau typecheck was run.

## Known integration blockers

- Several modules require a hierarchy not represented by the flat root-level export.
- ProfileService requires a relative Persistence/ProfileRepository module.
- Bootstrap.legacy.luau expects Services/PlayerDataService, Services/CreatureService, Services/HabitatService, and Services/CaptureService.
- init.luau requires child ModuleScripts named Combat and CaptureInput.
- Server.server.luau and Client.client.luau are 31-byte wrappers that require their parent module; intended parent and class must be confirmed.
- ServerStorage.HuntAssets creature templates are required by encounter and habitat code but are not supplied by the two empty GLTF exports.
- SG.luau and DP.luau are large scene-generation support modules; preserve them until their relationship to the live place is understood.

## Tests performed

- Read exported Luau files and searched require, WaitForChild, and FindFirstChild references.
- Inspected GLTF file sizes and contents.
- Not performed: Studio playtest, runtime require resolution, DataStore test, multiplayer test, asset validation, or automated Luau typecheck.

## Next steps

1. Compare inferred map against the actual Studio Explorer tree.
2. Confirm entry points and ModuleScript locations/classes.
3. Recover and verify ServerStorage.HuntAssets creature templates.
4. Build a Rojo project mapping only after source placement is confirmed.
5. Run Studio tests and record observed results.

## Entry template

### YYYY-MM-DD — Milestone / feature
- Implemented:
- Files changed:
- Tests performed:
- Test results:
- Known issues:
- Next steps:


## 2027-01-01 — Full static implementation audit

- Audited the complete checked-in gameplay modules, data definitions, profile persistence modules, entry wrappers, and the SG/DP scene-generation files on `kodo-prep`.
- Added `docs/IMPLEMENTATION_GAP_ANALYSIS.md` with confirmed blockers, persistence risks, design gaps, a proposed hierarchy, and a prioritized implementation plan.
- Confirmed that `init.luau` starts only the Combat and CaptureInput groups; no checked-in file invokes `Bootstrap.legacy.luau`. Verify whether an additional startup Script exists in the live Studio place before changing entry points.
- Confirmed that the source calls `RunService:BindToSimulation()`, which requires `Workspace.UseFixedSimulation`; the place setting is not available in this source-only repository.
- Confirmed only four creature definitions, one region, one weapon, one capture device, and four materials. Distinct creature behavior, full hybrid capture UI, expandable habitat, income, upgrades, rebirth, and cooperative systems are not implemented in the checked-in source.
- Identified persistence risk: PlayerRemoving clears the in-memory profile regardless of whether the release save succeeds.
- No gameplay Luau files were modified. No Luau typecheck, Roblox Studio playtest, DataStore test, asset validation, or multiplayer test was performed.
- `main` remains untouched; all documentation updates target `kodo-prep`.


## Complete static repository audit — 2027-01-01
- Completed full-file review of all tracked Luau modules on `kodo-prep`, including gameplay, capture, encounter, habitat, profile persistence/schema, item/region/creature definitions, and the SG/DP scene-generation helpers.
- Added `docs/COMPLETE_STATIC_AUDIT.md` with the full inventory, confirmed integration blockers, gameplay defects, persistence risks, design gaps, priorities, and runtime verification limits.
- Confirmed the Save release path does not show the previously suspected false-success-on-lease-loss behavior: UpdateAsync returning nil cancels the write and returns no updated value. The confirmed data-loss risk is that PlayerRemoving clears the in-memory profile after a failed release save.
- Additional findings: capture can consume a capsule before collection-capacity validation; CaptureService ignores habitat placement failure; Combat can damage a creature during another player's capture lock; all spawned creatures receive the same HeavyImpact weakness; the encounter list is a shared three-species clue prototype; habitat is four global plots with four display slots each; scene-generation helpers are not integrated with gameplay modules.
- No gameplay source was changed. No Luau compiler/typecheck, Roblox Studio playtest, live DataStore test, or asset validation was performed. Runtime hierarchy/settings remain unverified.
- `main` remains untouched; audit documentation is committed only to `kodo-prep`.
