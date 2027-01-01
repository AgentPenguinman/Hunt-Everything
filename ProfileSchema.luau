--!strict
-- Canonical, versioned player profile schema. Never trust saved tables without normalization.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("HuntEverything"):WaitForChild("Shared")
local items = require(shared:WaitForChild("Definitions"):WaitForChild("Items"))
local creatures = require(shared:WaitForChild("Definitions"):WaitForChild("Creatures"))

local schema = {}
schema.VERSION = 2
local MAX_COUNTER = 2_000_000_000
local MAX_OWNED_CREATURES = 200
local VARIANTS = {None = true, Shiny = true, Mutated = true, Elemental = true, Corrupted = true, Ancient = true}

local function safeInteger(value: any, fallback: number, minimum: number, maximum: number): number
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return math.clamp(math.floor(value), minimum, maximum)
end

local function copyAllowedSet(raw: any, allowed: {[string]: any}): {[string]: boolean}
	local result: {[string]: boolean} = {}
	if type(raw) ~= "table" then return result end
	for id in allowed do
		if raw[id] == true then result[id] = true end
	end
	return result
end

function schema.Default()
	local captureDevices = {}
	for id in items.CaptureDevices do
		captureDevices[id] = if id == "BasicCapsule" then 3 else 0
	end
	return {
		SchemaVersion = schema.VERSION,
		Wallet = {Crowns = 100},
		Progression = {WardenRank = 1, Ascension = 0, Insight = 0},
		Inventory = {
			Weapons = {TrailBlade = true},
			Materials = {},
			CaptureDevices = captureDevices,
			EquippedWeapon = "TrailBlade",
		},
		Collection = {OwnedCreatures = {}},
		Journal = {Discovered = {}, Research = {}},
		Stats = {HuntsCompleted = 0, BossesDefeated = 0, RareFinds = 0, LifetimeCrownsEarned = 0},
	}
end

function schema.Normalize(raw: any)
	local result = schema.Default()
	if type(raw) ~= "table" then return result end
	local oldVersion = if type(raw.SchemaVersion) == "number" then raw.SchemaVersion else 0
	if oldVersion > schema.VERSION then
		error("Profile schema is newer than this server build; refusing to overwrite it.")
	end

	local wallet = if type(raw.Wallet) == "table" then raw.Wallet else {}
	local progression = if type(raw.Progression) == "table" then raw.Progression else {}
	local inventory = if type(raw.Inventory) == "table" then raw.Inventory else {}
	local collection = if type(raw.Collection) == "table" then raw.Collection else {}
	local journal = if type(raw.Journal) == "table" then raw.Journal else {}
	local stats = if type(raw.Stats) == "table" then raw.Stats else {}

	result.Wallet.Crowns = safeInteger(wallet.Crowns, result.Wallet.Crowns, 0, MAX_COUNTER)
	result.Progression.WardenRank = safeInteger(progression.WardenRank, 1, 1, 100000)
	result.Progression.Ascension = safeInteger(progression.Ascension, 0, 0, 10000)
	result.Progression.Insight = safeInteger(progression.Insight, 0, 0, MAX_COUNTER)

	result.Inventory.Weapons = copyAllowedSet(inventory.Weapons, items.Weapons)
	result.Inventory.Weapons.TrailBlade = true
	result.Inventory.Materials = {}
	if type(inventory.Materials) == "table" then
		for id in items.Materials do
			result.Inventory.Materials[id] = safeInteger(inventory.Materials[id], 0, 0, MAX_COUNTER)
		end
	end
	result.Inventory.CaptureDevices = {}
	local savedDevices = if type(inventory.CaptureDevices) == "table" then inventory.CaptureDevices else {}
	for id in items.CaptureDevices do
		local fallback = if oldVersion < 2 and id == "BasicCapsule" then 3 else 0
		result.Inventory.CaptureDevices[id] = safeInteger(savedDevices[id], fallback, 0, MAX_COUNTER)
	end
	local equipped = inventory.EquippedWeapon
	if type(equipped) == "string" and result.Inventory.Weapons[equipped] then
		result.Inventory.EquippedWeapon = equipped
	end

	result.Journal.Discovered = copyAllowedSet(journal.Discovered, creatures)
	result.Journal.Research = {}
	if type(journal.Research) == "table" then
		for id in creatures do
			result.Journal.Research[id] = safeInteger(journal.Research[id], 0, 0, 100)
		end
	end
	if oldVersion < 2 and type(journal.Discovered) == "table" and journal.Discovered.Fernkip == true then
		result.Journal.Discovered.Mossling = true
		result.Journal.Research.Mossling = math.max(result.Journal.Research.Mossling or 0, safeInteger(journal.Research.Fernkip, 0, 0, 100))
	end

	local owned = collection.OwnedCreatures
	local seenIds: {[string]: boolean} = {}
	if type(owned) == "table" then
		for index = 1, math.min(#owned, MAX_OWNED_CREATURES) do
			local record = owned[index]
			if type(record) ~= "table" then continue end
			local creatureId = record.CreatureId
			local instanceId = record.InstanceId
			if type(creatureId) ~= "string" or creatures[creatureId] == nil then continue end
			if type(instanceId) ~= "string" or #instanceId < 8 or #instanceId > 64 or seenIds[instanceId] then continue end
			local variant = if type(record.Variant) == "string" and VARIANTS[record.Variant] then record.Variant else "None"
			seenIds[instanceId] = true
			table.insert(result.Collection.OwnedCreatures, {
				InstanceId = instanceId,
				CreatureId = creatureId,
				Rarity = creatures[creatureId].Rarity,
				Variant = variant,
				Level = safeInteger(record.Level, 1, 1, 100),
				CapturedAt = safeInteger(record.CapturedAt, 0, 0, MAX_COUNTER),
			})
		end
	end

	result.Stats.HuntsCompleted = safeInteger(stats.HuntsCompleted, 0, 0, MAX_COUNTER)
	result.Stats.BossesDefeated = safeInteger(stats.BossesDefeated, 0, 0, MAX_COUNTER)
	result.Stats.RareFinds = safeInteger(stats.RareFinds, 0, 0, MAX_COUNTER)
	result.Stats.LifetimeCrownsEarned = safeInteger(stats.LifetimeCrownsEarned, 0, 0, MAX_COUNTER)
	return result
end

return table.freeze(schema)