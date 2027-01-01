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
