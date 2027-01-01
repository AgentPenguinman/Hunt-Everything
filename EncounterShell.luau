--!strict
-- Data-driven, server-owned hunt reveals. One prompt per species keeps the three rarity routes discoverable.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local definitions = require(ReplicatedStorage.HuntEverything.Shared.Definitions.Creatures)
local service = {}
local activeSightings: {[string]: Model} = {}
local encounterSpecs = {
	Mossling = {Marker = "MosslingTrackTest", Position = Vector3.new(85, 1.15, 5), SpawnOffset = Vector3.new(0, 0, 8), Clue = "Fresh Mossling tracks"},
	Bramblejaw = {Marker = "BramblejawTrack", Position = Vector3.new(118, 1.15, -34), SpawnOffset = Vector3.new(0, 0, 8), Clue = "Thorn-scored bark"},
	Cinderkit = {Marker = "CinderkitTracks", Position = Vector3.new(160, 1.15, 22), SpawnOffset = Vector3.new(0, 0, 8), Clue = "Warm ember pawprints"},
}
local rarityColors = {
	Common = Color3.fromRGB(119, 173, 106),
	Uncommon = Color3.fromRGB(104, 183, 166),
	Rare = Color3.fromRGB(211, 131, 77),
}

local function ensureMarker(clueFolder: Instance, name: string, position: Vector3): BasePart
	local marker = clueFolder:FindFirstChild(name)
	if marker == nil then
		local part = Instance.new("Part")
		part.Name = name
		part.Size = Vector3.new(1, 1, 1)
		part.Position = position
		part.Anchored = true
		part.Transparency = 1
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Parent = clueFolder
		marker = part
	end
	assert(marker:IsA("BasePart"), name .. " must be a BasePart")
	return marker
end

local function createCreature(creatureId: string, position: Vector3): Model
	local definition = definitions[creatureId]
	assert(definition, "Unknown encounter species: " .. creatureId)
	local template = ServerStorage:WaitForChild("HuntAssets"):FindFirstChild(creatureId)
	assert(template and template:IsA("Model") and template.PrimaryPart, creatureId .. " model is not ready")
	local model = template:Clone()
	model.Name = creatureId .. "_Sighting"
	model:SetAttribute("CreatureId", creatureId)
	model:SetAttribute("DisplayName", definition.DisplayName)
	model:SetAttribute("Rarity", definition.Rarity)
	model:SetAttribute("EncounterState", "Active")
	model:SetAttribute("Weakness", "HeavyImpact")
	model:SetAttribute("RewardMaterial", definition.RewardMaterial)
	model:SetAttribute("RewardCount", definition.RewardCount)
	model:SetAttribute("RewardCrowns", definition.RewardCrowns)
	model:SetAttribute("RewardInsight", definition.RewardInsight)
	model:SetAttribute("CaptureLockedBy", 0)

	local boundsCFrame, boundsSize = model:GetBoundingBox()
	local currentPivot = model:GetPivot()
	local pivotToBoundsY = boundsCFrame.Position.Y - currentPivot.Position.Y
	local targetPivot = Vector3.new(position.X, position.Y + boundsSize.Y * 0.5 - pivotToBoundsY, position.Z)
	model:PivotTo(CFrame.new(targetPivot) * currentPivot.Rotation)

	local root = model.PrimaryPart
	root:SetAttribute("CreatureHealth", definition.MaxHealth)
	root:SetAttribute("CreatureMaxHealth", definition.MaxHealth)
	root:SetAttribute("CaptureThreshold", definition.CaptureThreshold)
	root:SetAttribute("AttackStyle", definition.AttackStyle)
	root:SetAttribute("AttackDamage", definition.AttackDamage)
	root:SetAttribute("AttackWindup", definition.AttackWindup)
	root:SetAttribute("AttackRecovery", definition.AttackRecovery)
	root:SetAttribute("AttackCooldown", definition.AttackCooldown)
	root:SetAttribute("AttackPhase", "Idle")
	root:SetAttribute("AttackTargetUserId", 0)
	root:SetAttribute("AttackEndsAt", 0)
	root:SetAttribute("AttackReadyAt", time() + 5)
	root:SetAttribute("LastHitUserId", 0)
	root:SetAttribute("Defeated", false)
	root:SetAttribute("Rewarded", false)

	local tag = Instance.new("BillboardGui")
	tag.Name = "SightingTag"
	tag.Size = UDim2.fromOffset(204, 46)
	tag.StudsOffsetWorldSpace = Vector3.new(0, boundsSize.Y * 0.68, 0)
	tag.AlwaysOnTop = true
	tag.MaxDistance = 90
	tag.Adornee = root
	local label = Instance.new("TextLabel")
	label.Name = "Name"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(24, 36, 33)
	label.BackgroundTransparency = 0.12
	label.Text = string.upper(definition.DisplayName) .. "  /  " .. string.upper(definition.Rarity)
	label.TextColor3 = Color3.fromRGB(240, 248, 230)
	label.TextStrokeTransparency = 0.72
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.Parent = tag
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = rarityColors[definition.Rarity] or Color3.fromRGB(150, 180, 150)
	stroke.Thickness = 1.5
	stroke.Parent = label
	tag.Parent = model

	local huntCreatures = Workspace:FindFirstChild("HuntCreatures")
	assert(huntCreatures and huntCreatures:IsA("Folder"), "HuntCreatures folder missing")
	model.Parent = huntCreatures
	activeSightings[creatureId] = model
	model.Destroying:Connect(function()
		if activeSightings[creatureId] == model then activeSightings[creatureId] = nil end
	end)
	return model
end

local function installPrompt(creatureId: string, clueFolder: Instance, spec: any)
	local definition = definitions[creatureId]
	local marker = ensureMarker(clueFolder, spec.Marker, spec.Position)
	local promptName = "Scout" .. creatureId
	local prompt = marker:FindFirstChild(promptName)
	if prompt == nil then
		local newPrompt = Instance.new("ProximityPrompt")
		newPrompt.Name = promptName
		newPrompt.ActionText = "Follow tracks"
		newPrompt.ObjectText = spec.Clue .. "  •  " .. definition.Rarity .. " " .. definition.DisplayName
		newPrompt.KeyboardKeyCode = Enum.KeyCode.E
		newPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		newPrompt.HoldDuration = 0.35
		newPrompt.MaxActivationDistance = 12
		newPrompt.RequiresLineOfSight = false
		newPrompt.Parent = marker
		prompt = newPrompt
	end
	assert(prompt:IsA("ProximityPrompt"), promptName .. " must be a ProximityPrompt")
	prompt.Triggered:Connect(function(player: Player)
		local current = activeSightings[creatureId]
		if current and current.Parent then return end
		local profile = player:FindFirstChild("HuntProfile")
		if profile == nil or profile:GetAttribute("Ready") ~= true then return end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root == nil or not root:IsA("BasePart") then return end
		if (root.Position - marker.Position).Magnitude > prompt.MaxActivationDistance + 6 then return end
		createCreature(creatureId, marker.Position + spec.SpawnOffset)
	end)
end

function service.Start()
	local huntCreatures = Workspace:FindFirstChild("HuntCreatures")
	if huntCreatures == nil then
		huntCreatures = Instance.new("Folder")
		huntCreatures.Name = "HuntCreatures"
		huntCreatures.Parent = Workspace
	end
	assert(huntCreatures:IsA("Folder"), "HuntCreatures must be a Folder")
	local region = Workspace:WaitForChild("Regions"):WaitForChild("VerdantReach")
	local clueFolder = region:WaitForChild("ClueVolumes")
	for creatureId in encounterSpecs do installPrompt(creatureId, clueFolder, encounterSpecs[creatureId]) end
	print("[HuntEverything] Three Verdant Reach encounter routes ready: Common Mossling, Uncommon Bramblejaw, Rare Cinderkit")
end

return service