--!strict
-- Assigns captured models to a player's companion glade and restores displays from profile data.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local profileService = require(script.Parent.PlayerDataService.ProfileService)
local creatures = require(ReplicatedStorage.HuntEverything.Shared.Definitions.Creatures)
local service = {}
local claimedPlots: {[number]: Player} = {}
local playerPlots: {[Player]: number} = {}
local playerFolders: {[Player]: Folder} = {}
local slotUse: {[Player]: {[number]: boolean}} = {}
local centers = {
	Vector3.new(-91, 1.25, -17),
	Vector3.new(-73, 1.25, -17),
	Vector3.new(-91, 1.25, 3),
	Vector3.new(-73, 1.25, 3),
}
local offsets = {
	Vector3.new(-3.2, 0, -3.1),
	Vector3.new(3.2, 0, -3.1),
	Vector3.new(-3.2, 0, 3.1),
	Vector3.new(3.2, 0, 3.1),
}

local rootFolder = Workspace:FindFirstChild("PlayerHabitats")
if rootFolder == nil then
	rootFolder = Instance.new("Folder")
	rootFolder.Name = "PlayerHabitats"
	rootFolder.Parent = Workspace
end

local function claimPlot(player: Player): number?
	if playerPlots[player] then return playerPlots[player] end
	for index = 1, #centers do
		if claimedPlots[index] == nil then
			claimedPlots[index] = player
			playerPlots[player] = index
			player:SetAttribute("HabitatPlotIndex", index)
			local folder = Instance.new("Folder")
			folder.Name = "Plot_" .. tostring(player.UserId)
			folder:SetAttribute("OwnerUserId", player.UserId)
			folder:SetAttribute("PlotIndex", index)
			folder.Parent = rootFolder
			playerFolders[player] = folder
			slotUse[player] = {}
			return index
		end
	end
	return nil
end

local function nextSlot(player: Player): number?
	local used = slotUse[player]
	if used == nil then return nil end
	for index = 1, #offsets do
		if not used[index] then
			used[index] = true
			return index
		end
	end
	return nil
end

function service.PlaceCapturedCreature(player: Player, record: any): (boolean, string?)
	if type(record) ~= "table" or type(record.CreatureId) ~= "string" then return false, "Invalid owned creature record." end
	local creature = creatures[record.CreatureId]
	if creature == nil then return false, "Unknown creature." end
	local plotIndex = claimPlot(player)
	local plotFolder = playerFolders[player]
	local slotIndex = nextSlot(player)
	if plotIndex == nil or plotFolder == nil or slotIndex == nil then
		return false, "The habitat display is full; the creature remains in your collection."
	end
	local template = ServerStorage:WaitForChild("HuntAssets"):FindFirstChild(record.CreatureId)
	if not template or not template:IsA("Model") or template.PrimaryPart == nil then
		slotUse[player][slotIndex] = nil
		return false, "Creature display model is not ready."
	end

	local display = template:Clone()
	display.Name = record.CreatureId .. "_" .. tostring(record.InstanceId)
	display:SetAttribute("CreatureId", record.CreatureId)
	display:SetAttribute("DisplayName", creature.DisplayName)
	display:SetAttribute("OwnedInstanceId", tostring(record.InstanceId))
	display:SetAttribute("Rarity", tostring(record.Rarity or creature.Rarity))
	display:SetAttribute("Variant", tostring(record.Variant or "None"))
	display:SetAttribute("EncounterState", "Habitat")
	local basePosition = centers[plotIndex] + offsets[slotIndex]
	local boundsCFrame, boundsSize = display:GetBoundingBox()
	local currentPivot = display:GetPivot()
	local pivotToBoundsY = boundsCFrame.Position.Y - currentPivot.Position.Y
	local targetPivot = Vector3.new(basePosition.X, basePosition.Y + boundsSize.Y * 0.5 - pivotToBoundsY, basePosition.Z)
	display:PivotTo(CFrame.new(targetPivot) * currentPivot.Rotation)
	for _, part in ipairs(display:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Anchored = part == display.PrimaryPart
		end
	end
	display.Parent = plotFolder
	return true
end

local function restoreOwned(player: Player)
	local snapshot = profileService.GetSnapshot(player)
	if snapshot == nil then return end
	claimPlot(player)
	for _, record in snapshot.Collection.OwnedCreatures do
		service.PlaceCapturedCreature(player, record)
	end
end

local function watchPlayer(player: Player)
	task.spawn(function()
		local profile = player:WaitForChild("HuntProfile", 30)
		if profile == nil then return end
		if profile:GetAttribute("Ready") ~= true then
			profile:GetAttributeChangedSignal("Ready"):Wait()
		end
		if player.Parent == Players then restoreOwned(player) end
	end)
end

function service.Start()
	for _, player in ipairs(Players:GetPlayers()) do watchPlayer(player) end
	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(function(player)
		local index = playerPlots[player]
		if index then claimedPlots[index] = nil end
		local folder = playerFolders[player]
		if folder then folder:Destroy() end
		playerPlots[player] = nil
		playerFolders[player] = nil
		slotUse[player] = nil
	end)
	print("[HuntEverything] Player habitat plots ready")
end

return service