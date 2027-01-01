--!strict
-- Phase 1/2 startup: validate authored definitions, then start server-owned systems.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local definitions = ReplicatedStorage:WaitForChild("HuntEverything"):WaitForChild("Shared"):WaitForChild("Definitions")
local creatures = require(definitions:WaitForChild("Creatures"))
local regions = require(definitions:WaitForChild("Regions"))

assert(type(creatures) == "table" and creatures.Mossling and creatures.Pebbleback, "Vertical slice creature definitions are missing")
assert(type(regions) == "table" and regions.VerdantReach, "Verdant Reach definition is missing")
for id, creature in creatures do
	assert(creature.Id == id, "Creature definition key/id mismatch: " .. tostring(id))
	assert(regions[creature.RegionId] ~= nil, "Creature references an unknown region: " .. id)
end
for id, region in regions do
	assert(region.Id == id, "Region definition key/id mismatch: " .. tostring(id))
	for _, creatureId in region.CreatureIds do
		assert(creatures[creatureId] ~= nil, "Region references an unknown creature: " .. creatureId)
	end
end
print("[HuntEverything] Phase 1 definitions validated: " .. tostring(#regions.VerdantReach.CreatureIds) .. " creatures in " .. regions.VerdantReach.DisplayName)

local playerData = require(script.Parent.Services.PlayerDataService:WaitForChild("ProfileService"))
playerData.Start()

local encounterShell = require(script.Parent.Services.CreatureService:WaitForChild("EncounterShell"))
encounterShell.Start()

local habitatService = require(script.Parent.Services:WaitForChild("HabitatService"))
habitatService.Start()

local captureService = require(script.Parent.Services:WaitForChild("CaptureService"))
captureService.Start()
