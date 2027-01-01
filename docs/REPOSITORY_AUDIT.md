# Repository Audit and Roblox Integration Map

Audit scope: GitHub source snapshot on 2027-01-01. Static source review only; this is not a Roblox Studio runtime test.

## 1. Source inventory

| File | Observed role / evidence |
|---|---|
| init.luau | Shared gameplay input/prediction module; requires child modules Combat and CaptureInput. |
| Combat.luau | Combat input group and server-side creature damage logic. |
| CaptureInput.luau | Capture input action group. |
| Bootstrap.legacy.luau | Legacy startup module; expects shared definitions and service modules under Services. |
| CaptureService.luau | Server capture flow; requires sibling PlayerDataService.ProfileService and HabitatService. |
| HabitatService.luau | Habitat display/placement; requires sibling PlayerDataService.ProfileService and shared creature definitions. |
| EncounterShell.luau | Encounter spawning; requires ReplicatedStorage.HuntEverything.Shared.Definitions.Creatures and ServerStorage.HuntAssets templates. |
| ProfileService.luau | Profile lifecycle; requires shared definitions/types and relative Persistence.ProfileRepository. |
| ProfileRepository.luau | DataStore/session repository; requires ReplicatedStorage.HuntEverything.Shared.Types.ProfileSchema. |
| ProfileSchema.luau | Versioned player schema; requires shared Definitions.Items and Definitions.Creatures. |
| Creatures.luau | Creature definitions module. |
| Items.luau | Item definitions module. |
| Regions.luau | Region definitions module. |
| GameTypes.luau | Shared type definitions. |
| Server.server.luau | 31-byte wrapper: require(script.Parent).Start(). |
| Client.client.luau | 31-byte wrapper: require(script.Parent).Start(). |
| DP.luau | Decal/geometry helper used by scene-generation source. |
| SG.luau | Large scene-generation runtime module. |

The two GLTF exports are each 166 bytes and have identical content. Their scene/node arrays are empty, so they do not provide usable creature models.

## 2. Inferred Roblox hierarchy

This is a provisional dependency map, not a claim that the live Studio place already has this structure.

    ReplicatedStorage
    └── HuntEverything
        └── Shared
            ├── Definitions
            │   ├── Creatures (ModuleScript)
            │   ├── Items (ModuleScript)
            │   └── Regions (ModuleScript)
            └── Types
                ├── GameTypes (ModuleScript)
                └── ProfileSchema (ModuleScript)

    ServerScriptService
    └── HuntEverything
        ├── Services
        │   ├── CaptureService (ModuleScript)
        │   ├── HabitatService (ModuleScript)
        │   ├── CreatureService
        │   │   └── EncounterShell (ModuleScript)
        │   └── PlayerDataService
        │       └── ProfileService (ModuleScript)
        ├── Persistence
        │   └── ProfileRepository (ModuleScript)
        └── Bootstrap (legacy startup path; verify before use)

    StarterPlayer
    └── StarterPlayerScripts
        └── Client (LocalScript wrapper; parent module unresolved)

## 3. Confirmed path dependencies

- Shared definitions: ReplicatedStorage.HuntEverything.Shared.Definitions.
- Shared profile schema: ReplicatedStorage.HuntEverything.Shared.Types.ProfileSchema.
- ProfileRepository is required from ProfileService through a relative Persistence folder three parents above that module.
- CaptureService expects sibling PlayerDataService.ProfileService and HabitatService.
- HabitatService expects sibling PlayerDataService.ProfileService.
- Bootstrap.legacy.luau expects Services.PlayerDataService.ProfileService, Services.CreatureService.EncounterShell, Services.HabitatService, and Services.CaptureService.
- Encounter and habitat modules expect ServerStorage.HuntAssets with a Model template per creature ID; each template needs a PrimaryPart.

## 4. Conflicts and unresolved questions

1. Two startup layouts appear to coexist. Bootstrap.legacy.luau uses a Services hierarchy that differs from the relative paths used by CaptureService and HabitatService. Do not assume this legacy bootstrap is active.
2. Both entry wrappers require their parent module. Confirm their intended parent and client/server use before moving them.
3. Persistence placement must match ProfileService's relative require path.
4. A separate CreatureService wrapper source file is not present, although Bootstrap.legacy expects a CreatureService container.
5. The two GLTF files are empty. Runtime templates in ServerStorage.HuntAssets need a separate verified export/recovery path.
6. Preserve SG.luau and DP.luau until their relationship to the current Studio scene is understood.

## 5. Safe integration rules for Kodo

- Treat root-level Luau files as source archive inputs, not automatically placed Roblox instances.
- Do not move, rename, delete, or rewrite gameplay modules before resolving path dependencies.
- Do not replace the legacy bootstrap or entry wrappers without checking the actual Studio tree and playtest behavior.
- Do not create empty placeholder creature templates and call the asset requirement complete.
- Keep main as the untouched baseline; work on kodo-prep or a later feature branch.
- Create a Rojo project file only after intended hierarchy and script classes are verified.
- Validate Roblox APIs in Studio. Static review cannot prove runtime compatibility.

## 6. Studio verification checklist

- [ ] Locate actual server startup Script and its parent ModuleScript.
- [ ] Locate actual client LocalScript and its parent ModuleScript.
- [ ] Verify shared Definitions and Types under ReplicatedStorage.HuntEverything.Shared.
- [ ] Verify relative Persistence.ProfileRepository path.
- [ ] Verify service module parent/child relationships.
- [ ] Verify ServerStorage.HuntAssets contents and PrimaryParts.
- [ ] Run a Studio playtest and inspect Output for missing module errors.
- [ ] Test combat, capture, habitat placement, profile load/save, and respawn.


## 7. Static implementation findings (2027-01-01)

The detailed findings and prioritized plan are in [docs/IMPLEMENTATION_GAP_ANALYSIS.md](IMPLEMENTATION_GAP_ANALYSIS.md). Key confirmed findings:

- The checked-in server wrapper calls the parent module's `Start()`; `init.luau` starts only the Combat and CaptureInput groups. No checked-in file invokes `Bootstrap.legacy.luau`, which is the only source that starts ProfileService, EncounterShell, HabitatService, and CaptureService. An additional Studio-only startup script may exist, so this must be checked in Explorer before changing entry points.
- `init.luau` calls `RunService:BindToSimulation()`. Roblox documents this binding as requiring `Workspace.UseFixedSimulation`; the repository does not set it and contains no place file to verify the setting.
- The code defines four creatures, one region, one weapon, one capture device, and four materials. Pebbleback is defined but omitted from the region encounter list; the GDD roster uses Emberkit while the code uses Cinderkit.
- Creature BehaviorId/AttackStyle/Weaknesses/Resistances are not implemented as distinct combat behavior. EncounterShell assigns the same HeavyImpact weakness to each spawned creature.
- Capture is a two-press timing prototype. There is no checked-in client listener for CaptureRemote messages, capsule projectile, or capture challenge UI.
- Habitat is limited to four global plots with four fixed display slots each; income and expansion are absent.
- Persistence has a useful UpdateAsync/lease/autosave foundation, but PlayerRemoving clears the in-memory profile even when saveProfile fails.
- The two GLTF exports are empty; required ServerStorage.HuntAssets models remain unverified.

Static review only. No gameplay code was changed and no Studio/runtime tests were run.
