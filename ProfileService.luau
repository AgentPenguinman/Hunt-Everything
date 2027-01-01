--!strict
-- Server-owned player profile lifecycle and controlled progression mutations.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("HuntEverything"):WaitForChild("Shared")
local definitions = shared:WaitForChild("Definitions")
local items = require(definitions:WaitForChild("Items"))
local creatures = require(definitions:WaitForChild("Creatures"))
local schema = require(shared:WaitForChild("Types"):WaitForChild("ProfileSchema"))
local repository = require(script.Parent.Parent.Parent:WaitForChild("Persistence"):WaitForChild("ProfileRepository"))

local service = {}
local profiles: {[Player]: any} = {}
local loading: {[Player]: boolean} = {}
local started = false
local shuttingDown = false
local AUTOSAVE_SECONDS = 60
local MAX_COUNTER = 2_000_000_000

local function expose(player: Player, data: any)
	local view = player:FindFirstChild("HuntProfile")
	if view == nil then
		view = Instance.new("Folder")
		view.Name = "HuntProfile"
		view.Parent = player
	end
	assert(view:IsA("Folder"))
	if view:GetAttribute("Ready") ~= true then
		view:SetAttribute("Ready", false)
	end
	view:SetAttribute("Crowns", data.Wallet.Crowns)
	view:SetAttribute("WardenRank", data.Progression.WardenRank)
	view:SetAttribute("Ascension", data.Progression.Ascension)
	view:SetAttribute("Insight", data.Progression.Insight)
	view:SetAttribute("HuntsCompleted", data.Stats.HuntsCompleted)
	view:SetAttribute("BossesDefeated", data.Stats.BossesDefeated)
	view:SetAttribute("RareFinds", data.Stats.RareFinds)
	view:SetAttribute("EquippedWeapon", data.Inventory.EquippedWeapon)

	local materials = view:FindFirstChild("Materials")
	if materials == nil then
		materials = Instance.new("Folder")
		materials.Name = "Materials"
		materials.Parent = view
	end
	for id in items.Materials do
		local count = materials:FindFirstChild(id)
		if count == nil then
			count = Instance.new("IntValue")
			count.Name = id
			count.Parent = materials
		end
		assert(count:IsA("IntValue"))
		count.Value = data.Inventory.Materials[id] or 0
	end

	local weapons = view:FindFirstChild("Weapons")
	if weapons == nil then
		weapons = Instance.new("Folder")
		weapons.Name = "Weapons"
		weapons.Parent = view
	end
	for id in items.Weapons do
		local owned = weapons:FindFirstChild(id)
		if owned == nil then
			owned = Instance.new("BoolValue")
			owned.Name = id
			owned.Parent = weapons
		end
		assert(owned:IsA("BoolValue"))
		owned.Value = data.Inventory.Weapons[id] == true
	end

	local captureDevices = view:FindFirstChild("CaptureDevices")
	if captureDevices == nil then
		captureDevices = Instance.new("Folder")
		captureDevices.Name = "CaptureDevices"
		captureDevices.Parent = view
	end
	for id in items.CaptureDevices do
		local count = captureDevices:FindFirstChild(id)
		if count == nil then
			count = Instance.new("IntValue")
			count.Name = id
			count.Parent = captureDevices
		end
		assert(count:IsA("IntValue"))
		count.Value = data.Inventory.CaptureDevices[id] or 0
	end

	local ownedFolder = view:FindFirstChild("OwnedCreatures")
	if ownedFolder == nil then
		ownedFolder = Instance.new("Folder")
		ownedFolder.Name = "OwnedCreatures"
		ownedFolder.Parent = view
	end
	local seenOwned: {[string]: boolean} = {}
	for _, record in data.Collection.OwnedCreatures do
		seenOwned[record.InstanceId] = true
		local value = ownedFolder:FindFirstChild(record.InstanceId)
		if value == nil then
			value = Instance.new("StringValue")
			value.Name = record.InstanceId
			value.Parent = ownedFolder
		end
		assert(value:IsA("StringValue"))
		value.Value = record.CreatureId
		value:SetAttribute("Rarity", record.Rarity)
		value:SetAttribute("Variant", record.Variant)
		value:SetAttribute("Level", record.Level)
		value:SetAttribute("CapturedAt", record.CapturedAt)
	end
	for _, value in ownedFolder:GetChildren() do
		if not seenOwned[value.Name] then value:Destroy() end
	end
	view:SetAttribute("Ready", true)
end

local function saveProfile(player: Player, release: boolean): boolean
	local session = profiles[player]
	if session == nil or session.Released then return true end
	local waitCount = 0
	while session.Saving and waitCount < 200 do
		waitCount += 1
		task.wait(0.05)
	end
	if session.Saving then
		warn("[HuntEverything] Timed out waiting for profile save: " .. player.Name)
		return false
	end
	session.Saving = true
	local success, message = repository.Save(player.UserId, session.SessionId, schema.Normalize(session.Data), release)
	session.Saving = false
	if success then
		session.Dirty = false
		if release then session.Released = true end
		return true
	end
	warn("[HuntEverything] Could not save " .. player.Name .. ": " .. tostring(message))
	return false
end

local function loadPlayer(player: Player)
	if loading[player] or profiles[player] then return end
	loading[player] = true
	local sessionId = HttpService:GenerateGUID(false)
	local acquired, data, message = repository.Acquire(player.UserId, sessionId)
	if not acquired then
		loading[player] = nil
		warn("[HuntEverything] Profile load failed for " .. player.Name .. ": " .. tostring(message))
		if player.Parent == Players then
			player:Kick("Your expedition data could not load. Please rejoin in a moment.")
		end
		return
	end
	if player.Parent ~= Players then
		repository.Save(player.UserId, sessionId, data, true)
		loading[player] = nil
		return
	end
	local normalized = schema.Normalize(data)
	profiles[player] = {Data = normalized, SessionId = sessionId, Dirty = false, Saving = false}
	loading[player] = nil
	expose(player, normalized)
	print("[HuntEverything] Profile ready for " .. player.Name)
end

local function setDirty(player: Player, session: any)
	session.Dirty = true
	expose(player, session.Data)
end

local function validPositiveInteger(amount: any): boolean
	return type(amount) == "number"
		and amount == amount
		and amount ~= math.huge
		and amount ~= -math.huge
		and amount >= 1
		and amount <= 10000000
		and amount % 1 == 0
end

function service.GetSnapshot(player: Player)
	local session = profiles[player]
	if session == nil then return nil end
	return schema.Normalize(session.Data)
end

function service.GrantCrowns(player: Player, amount: number): (boolean, string?)
	local session = profiles[player]
	if session == nil then return false, "Profile is not ready." end
	if not validPositiveInteger(amount) then return false, "Amount must be a positive whole number." end
	local current = session.Data.Wallet.Crowns
	local nextValue = math.min(MAX_COUNTER, current + amount)
	local granted = nextValue - current
	session.Data.Wallet.Crowns = nextValue
	session.Data.Stats.LifetimeCrownsEarned = math.min(MAX_COUNTER, session.Data.Stats.LifetimeCrownsEarned + granted)
	setDirty(player, session)
	return true
end

function service.SpendCrowns(player: Player, amount: number): (boolean, string?)
	local session = profiles[player]
	if session == nil then return false, "Profile is not ready." end
	if not validPositiveInteger(amount) then return false, "Amount must be a positive whole number." end
	if session.Data.Wallet.Crowns < amount then return false, "Not enough Crowns." end
	session.Data.Wallet.Crowns -= amount
	setDirty(player, session)
	return true
end

function service.GrantInsight(player: Player, amount: number): (boolean, string?)
	local session = profiles[player]
	if session == nil then return false, "Profile is not ready." end
	if not validPositiveInteger(amount) then return false, "Amount must be a positive whole number." end
	session.Data.Progression.Insight = math.min(MAX_COUNTER, session.Data.Progression.Insight + amount)
	setDirty(player, session)
	return true
end

function service.GrantMaterial(player: Player, materialId: string, amount: number): (boolean, string?)
	local session = profiles[player]
	if session == nil then return false, "Profile is not ready." end
	if type(materialId) ~= "string" or items.Materials[materialId] == nil then return false, "Unknown material." end
	if not validPositiveInteger(amount) then return false, "Amount must be a positive whole number." end
	local current = session.Data.Inventory.Materials[materialId] or 0
	session.Data.Inventory.Materials[materialId] = math.min(MAX_COUNTER, current + amount)
	setDirty(player, session)
	return true
end

function service.ConsumeMaterial(player: Player, materialId: string, amount: number): (boolean, string?)
	local session = profiles[player]
	if session == nil then return false, "Profile is not ready." end
	if type(materialId) ~= "string" or items.Materials[materialId] == nil then return false, "Unknown material." end
	if not validPositiveInteger(amount) then return false, "Amount must be a positive whole number." end
	local current = session.Data.Inventory.Materials[materialId] or 0
	if current < amount then return false, "Not enough material." end
	session.Data.Inventory.Materials[materialId] = current - amount
	setDirty(player, session)
	return true
end

function service.GrantWeapon(player: Player, weaponId: string): (boolean, string?)
	local session = profiles[player]
	if session == nil then return false, "Profile is not ready." end
	if type(weaponId) ~= "string" or items.Weapons[weaponId] == nil then return false, "Unknown weapon." end
	session.Data.Inventory.Weapons[weaponId] = true
	setDirty(player, session)
	return true
end

function service.EquipWeapon(player: Player, weaponId: string): (boolean, string?)
	local session = profiles[player]
	if session == nil then return false, "Profile is not ready." end
	if type(weaponId) ~= "string" or items.Weapons[weaponId] == nil then return false, "Unknown weapon." end
	if session.Data.Inventory.Weapons[weaponId] ~= true then return false, "Weapon is not owned." end
	session.Data.Inventory.EquippedWeapon = weaponId
	setDirty(player, session)
	return true
end

function service.GetCaptureDeviceCount(player: Player, deviceId: string): number
	local session = profiles[player]
	if session == nil or items.CaptureDevices[deviceId] == nil then return 0 end
	return session.Data.Inventory.CaptureDevices[deviceId] or 0
end

function service.ConsumeCaptureDevice(player: Player, deviceId: string, amount: number): (boolean, string?)
	local session = profiles[player]
	if session == nil then return false, "Profile is not ready." end
	if type(deviceId) ~= "string" or items.CaptureDevices[deviceId] == nil then return false, "Unknown capture device." end
	if not validPositiveInteger(amount) then return false, "Amount must be a positive whole number." end
	local current = session.Data.Inventory.CaptureDevices[deviceId] or 0
	if current < amount then return false, "Not enough capture devices." end
	session.Data.Inventory.CaptureDevices[deviceId] = current - amount
	setDirty(player, session)
	return true
end

function service.AddOwnedCreature(player: Player, creatureId: string, variant: string?): (boolean, any)
	local session = profiles[player]
	local creature = creatures[creatureId]
	if session == nil then return false, "Profile is not ready." end
	if creature == nil then return false, "Unknown creature." end
	if #session.Data.Collection.OwnedCreatures >= 200 then return false, "Collection is full." end
	local allowedVariants = {None = true, Shiny = true, Mutated = true, Elemental = true, Corrupted = true, Ancient = true}
	local finalVariant = if type(variant) == "string" and allowedVariants[variant] then variant else "None"
	local record = {
		InstanceId = HttpService:GenerateGUID(false),
		CreatureId = creatureId,
		Rarity = creature.Rarity,
		Variant = finalVariant,
		Level = 1,
		CapturedAt = os.time(),
	}
	table.insert(session.Data.Collection.OwnedCreatures, record)
	local firstDiscovery = session.Data.Journal.Discovered[creatureId] ~= true
	session.Data.Journal.Discovered[creatureId] = true
	if firstDiscovery and (creature.Rarity == "Rare" or creature.Rarity == "Epic" or creature.Rarity == "Legendary" or creature.Rarity == "Mythical" or creature.Rarity == "Secret" or creature.Rarity == "Divine") then
		session.Data.Stats.RareFinds = math.min(MAX_COUNTER, session.Data.Stats.RareFinds + 1)
	end
	setDirty(player, session)
	return true, table.clone(record)
end

function service.RecordHunt(player: Player, creatureId: string): (boolean, string?)
	local session = profiles[player]
	local creature = creatures[creatureId]
	if session == nil then return false, "Profile is not ready." end
	if creature == nil then return false, "Unknown creature." end
	session.Data.Stats.HuntsCompleted = math.min(MAX_COUNTER, session.Data.Stats.HuntsCompleted + 1)
	local firstDiscovery = session.Data.Journal.Discovered[creatureId] ~= true
	session.Data.Journal.Discovered[creatureId] = true
	session.Data.Journal.Research[creatureId] = math.min(100, (session.Data.Journal.Research[creatureId] or 0) + 25)
	if firstDiscovery and (creature.Rarity == "Rare" or creature.Rarity == "Epic" or creature.Rarity == "Legendary" or creature.Rarity == "Mythical" or creature.Rarity == "Secret" or creature.Rarity == "Divine") then
		session.Data.Stats.RareFinds = math.min(MAX_COUNTER, session.Data.Stats.RareFinds + 1)
	end
	setDirty(player, session)
	return true
end

function service.Start()
	if started then return end
	started = true
	Players.PlayerAdded:Connect(function(player)
		task.spawn(loadPlayer, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		saveProfile(player, true)
		profiles[player] = nil
		loading[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(loadPlayer, player)
	end
	task.spawn(function()
		while not shuttingDown do
			task.wait(AUTOSAVE_SECONDS)
			if shuttingDown then break end
			for player in profiles do
				task.spawn(saveProfile, player, false)
			end
		end
	end)
	game:BindToClose(function()
		shuttingDown = true
		local remaining = 0
		for player in profiles do
			remaining += 1
			task.spawn(function()
				saveProfile(player, true)
				remaining -= 1
			end)
		end
		local deadline = os.clock() + 25
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
	print("[HuntEverything] Player data service started")
end

return service