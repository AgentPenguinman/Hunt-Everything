--!strict
-- Shared Server Authority entry point for all predicted gameplay.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CONTEXT_NAME = "GameplayContext"
local GROUPS: {any} = {require(script.Combat), require(script.CaptureInput)}

local module = {}

local function ensureInputContext(player: Player)
	local context = player:FindFirstChild(CONTEXT_NAME)
	if context == nil then
		context = Instance.new("InputContext")
		context.Name = CONTEXT_NAME
		context.Parent = player
	end
	assert(context:IsA("InputContext"), "GameplayContext must be an InputContext")
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			local action = context:FindFirstChild(spec.Name)
			if action == nil then
				action = Instance.new("InputAction")
				action.Name = spec.Name
				action.Type = spec.Type
				action.Parent = context
			end
			assert(action:IsA("InputAction"), spec.Name .. " must be an InputAction")
			for _, keyCode in spec.Keys or {} do
				local bindingName = "Key_" .. keyCode.Name
				if action:FindFirstChild(bindingName) == nil then
					local binding = Instance.new("InputBinding")
					binding.Name = bindingName
					binding.KeyCode = keyCode
					binding.Parent = action
				end
			end
			if spec.Scriptable and action:FindFirstChild("UIBinding") == nil then
				local binding = Instance.new("InputBinding")
				binding.Name = "UIBinding"
				binding.Type = Enum.InputBindingType.Scriptable
				binding.Parent = action
			end
		end
	end
end

function module.Simulate(deltaTime: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character == nil then continue end
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local context = player:FindFirstChild(CONTEXT_NAME)
		if root == nil or humanoid == nil or context == nil then continue end
		if RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then continue end
		for _, group in GROUPS do
			if group.SimulatePlayer then
				group.SimulatePlayer(player, humanoid, root, context, deltaTime)
			end
		end
	end
	for _, group in GROUPS do
		if group.Simulate then group.Simulate(deltaTime) end
	end
end

function module.Start()
	local seen = {}
	for _, group in GROUPS do
		for _, spec in group.Actions or {} do
			assert(not seen[spec.Name], "Duplicate InputAction name: " .. spec.Name)
			assert(spec.Name ~= "JumpAction", "JumpAction is reserved by Roblox controls")
			seen[spec.Name] = true
		end
		if group.Start then group.Start() end
	end
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(ensureInputContext)
		for _, player in Players:GetPlayers() do
			ensureInputContext(player)
		end
	end
	RunService:BindToSimulation(module.Simulate)
end

return module
