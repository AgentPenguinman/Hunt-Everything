--!strict
-- Predicted player combat input plus server-owned creature telegraphs and damage.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local group = {}
local profileService: any = nil
local LIGHT_DAMAGE = 24
local HEAVY_DAMAGE = 40
local CREATURE_RANGE = 14
local PLAYER_MAX_HEALTH = 100
local PLAYER_MAX_STAMINA = 100

group.Actions = {
	{Name = "LightAttackAction", Type = Enum.InputActionType.Bool, Keys = {Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2}, Scriptable = true},
	{Name = "HeavyAttackAction", Type = Enum.InputActionType.Bool, Keys = {Enum.KeyCode.R, Enum.KeyCode.ButtonY}, Scriptable = true},
	{Name = "DodgeAction", Type = Enum.InputActionType.Bool, Keys = {Enum.KeyCode.Q, Enum.KeyCode.ButtonB}, Scriptable = true},
	{Name = "BlockAction", Type = Enum.InputActionType.Bool, Keys = {Enum.KeyCode.F, Enum.KeyCode.ButtonL2}, Scriptable = true},
}

local function actionPressed(context: Instance, root: BasePart, actionName: string, previousAttribute: string): boolean
	local action = context:FindFirstChild(actionName)
	local held = action ~= nil and action:IsA("InputAction") and action:GetState() == true
	local wasHeld = root:GetAttribute(previousAttribute) == true
	root:SetAttribute(previousAttribute, held)
	return held and not wasHeld
end

local function findCreatureInRange(position: Vector3, maxRange: number): (Model?, BasePart?)
	local creatures = Workspace:FindFirstChild("HuntCreatures")
	if creatures == nil then return nil, nil end
	local bestModel: Model? = nil
	local bestRoot: BasePart? = nil
	local bestDistance = maxRange
	for _, instance in creatures:GetChildren() do
		local state = instance:GetAttribute("EncounterState")
		if not instance:IsA("Model") or (state ~= "Active" and state ~= "Weakened") then continue end
		local creatureRoot = instance.PrimaryPart
		if creatureRoot == nil then continue end
		local health = creatureRoot:GetAttribute("CreatureHealth")
		if type(health) ~= "number" or health <= 0 then continue end
		local distance = (creatureRoot.Position - position).Magnitude
		if distance <= bestDistance then
			bestDistance = distance
			bestModel = instance
			bestRoot = creatureRoot
		end
	end
	return bestModel, bestRoot
end

local function serverDamageCreature(player: Player, playerRoot: BasePart, heavy: boolean)
	local model, creatureRoot = findCreatureInRange(playerRoot.Position, CREATURE_RANGE)
	if model == nil or creatureRoot == nil then return end
	local health = creatureRoot:GetAttribute("CreatureHealth")
	if type(health) ~= "number" or health <= 0 then return end
	local damage = if heavy then HEAVY_DAMAGE else LIGHT_DAMAGE
	if heavy and model:GetAttribute("Weakness") == "HeavyImpact" then
		damage += 12
	end
	local nextHealth = math.max(0, health - damage)
	creatureRoot:SetAttribute("CreatureHealth", nextHealth)
	creatureRoot:SetAttribute("LastHitUserId", player.UserId)
	creatureRoot:SetAttribute("LastHitAt", time())
	if nextHealth <= 0 then
		creatureRoot:SetAttribute("Defeated", true)
	elseif nextHealth <= (creatureRoot:GetAttribute("CaptureThreshold") or 20) then
		model:SetAttribute("EncounterState", "Weakened")
		creatureRoot:SetAttribute("AttackPhase", "Recover")
		creatureRoot:SetAttribute("AttackEndsAt", time() + 0.7)
	end
end

local function startAttack(player: Player, humanoid: Humanoid, root: BasePart, heavy: boolean, now: number)
	local stamina = root:GetAttribute("HuntStamina") or PLAYER_MAX_STAMINA
	local staminaCost = if heavy then 28 else 0
	if stamina < staminaCost then return end
	local readyAttribute = if heavy then "HeavyReadyAt" else "LightReadyAt"
	local readyAt = root:GetAttribute(readyAttribute) or 0
	if now < readyAt then return end
	if heavy then
		root:SetAttribute(readyAttribute, now + 0.95)
		root:SetAttribute("HuntStamina", stamina - staminaCost)
	else
		root:SetAttribute(readyAttribute, now + 0.42)
	end
	root:SetAttribute("LastHuntAction", if heavy then "Heavy" else "Light")
	root:SetAttribute("HuntActionTime", now)
	root:SetAttribute("HuntActionSerial", (root:GetAttribute("HuntActionSerial") or 0) + 1)
	if RunService:IsServer() then
		serverDamageCreature(player, root, heavy)
	end
end

local function simulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, context: Instance, deltaTime: number)
	local now = time()
	if root:GetAttribute("HuntHealth") == nil then root:SetAttribute("HuntHealth", PLAYER_MAX_HEALTH) end
	if root:GetAttribute("HuntMaxHealth") == nil then root:SetAttribute("HuntMaxHealth", PLAYER_MAX_HEALTH) end
	if root:GetAttribute("HuntStamina") == nil then root:SetAttribute("HuntStamina", PLAYER_MAX_STAMINA) end
	if root:GetAttribute("HuntMaxStamina") == nil then root:SetAttribute("HuntMaxStamina", PLAYER_MAX_STAMINA) end
	if root:GetAttribute("HuntActionSerial") == nil then root:SetAttribute("HuntActionSerial", 0) end

	local stamina = root:GetAttribute("HuntStamina") or PLAYER_MAX_STAMINA
	local blockAction = context:FindFirstChild("BlockAction")
	local blocking = blockAction ~= nil and blockAction:IsA("InputAction") and blockAction:GetState() == true
	if blocking and stamina > 0 then
		stamina = math.max(0, stamina - 12 * deltaTime)
		root:SetAttribute("HuntBlocking", true)
	else
		root:SetAttribute("HuntBlocking", false)
		stamina = math.min(PLAYER_MAX_STAMINA, stamina + 18 * deltaTime)
	end
	root:SetAttribute("HuntStamina", stamina)

	local dodgePressed = actionPressed(context, root, "DodgeAction", "DodgeWasHeld")
	local dodgeReadyAt = root:GetAttribute("DodgeReadyAt") or 0
	if dodgePressed and now >= dodgeReadyAt and stamina >= 22 then
		local moveDirection = humanoid.MoveDirection
		local direction = if moveDirection.Magnitude > 0.1 then moveDirection.Unit else root.CFrame.LookVector
		root:ApplyImpulse(direction * root.AssemblyMass * 42)
		root:SetAttribute("DodgeReadyAt", now + 1.05)
		root:SetAttribute("DodgeEndsAt", now + 0.34)
		stamina = math.max(0, stamina - 22)
		root:SetAttribute("HuntStamina", stamina)
		root:SetAttribute("LastHuntAction", "Dodge")
		root:SetAttribute("HuntActionTime", now)
		root:SetAttribute("HuntActionSerial", (root:GetAttribute("HuntActionSerial") or 0) + 1)
	end

	local lightPressed = actionPressed(context, root, "LightAttackAction", "LightWasHeld")
	local heavyPressed = actionPressed(context, root, "HeavyAttackAction", "HeavyWasHeld")
	if heavyPressed then
		startAttack(player, humanoid, root, true, now)
	elseif lightPressed then
		startAttack(player, humanoid, root, false, now)
	end
end

local function nearestPlayer(position: Vector3, maxRange: number): (Player?, BasePart?)
	local bestPlayer: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDistance = maxRange
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root == nil or not root:IsA("BasePart") then continue end
		local distance = (root.Position - position).Magnitude
		if distance < bestDistance then
			bestDistance = distance
			bestPlayer = player
			bestRoot = root
		end
	end
	return bestPlayer, bestRoot
end

local function simulateCreatureAttacks()
	if not RunService:IsServer() then return end
	local creatures = Workspace:FindFirstChild("HuntCreatures")
	if creatures == nil then return end
	local now = time()
	for _, instance in creatures:GetChildren() do
		if not instance:IsA("Model") or instance:GetAttribute("EncounterState") ~= "Active" then continue end
		local creatureRoot = instance.PrimaryPart
		if creatureRoot == nil then continue end
		local health = creatureRoot:GetAttribute("CreatureHealth")
		if type(health) ~= "number" or health <= 0 then continue end
		local phase = creatureRoot:GetAttribute("AttackPhase") or "Idle"
		local endsAt = creatureRoot:GetAttribute("AttackEndsAt") or 0

		if phase == "Idle" then
			local readyAt = creatureRoot:GetAttribute("AttackReadyAt") or 0
			if now >= readyAt then
				local target, targetRoot = nearestPlayer(creatureRoot.Position, 18)
				if target and targetRoot then
					creatureRoot:SetAttribute("AttackTargetUserId", target.UserId)
					creatureRoot:SetAttribute("AttackPhase", "Telegraph")
					creatureRoot:SetAttribute("AttackEndsAt", now + (creatureRoot:GetAttribute("AttackWindup") or 1.15))
				else
					creatureRoot:SetAttribute("AttackReadyAt", now + 0.75)
				end
			end
		elseif phase == "Telegraph" and now >= endsAt then
			local targetUserId = creatureRoot:GetAttribute("AttackTargetUserId")
			for _, target in Players:GetPlayers() do
				if target.UserId ~= targetUserId then continue end
				local character = target.Character
				local targetRoot = character and character:FindFirstChild("HumanoidRootPart")
				if targetRoot and targetRoot:IsA("BasePart") then
					local distance = (targetRoot.Position - creatureRoot.Position).Magnitude
					local dodgeEndsAt = targetRoot:GetAttribute("DodgeEndsAt") or 0
					local healthNow = targetRoot:GetAttribute("HuntHealth") or PLAYER_MAX_HEALTH
					if distance <= 10 and now > dodgeEndsAt and healthNow > 0 then
						local blocking = targetRoot:GetAttribute("HuntBlocking") == true
						local attackDamage = creatureRoot:GetAttribute("AttackDamage") or 18
						local damage = if blocking then math.max(5, math.floor(attackDamage * 0.28)) else attackDamage
						targetRoot:SetAttribute("HuntHealth", math.max(0, healthNow - damage))
						targetRoot:SetAttribute("HuntLastDamageAt", now)
					end
				end
			end
			creatureRoot:SetAttribute("AttackPhase", "Recover")
			creatureRoot:SetAttribute("AttackEndsAt", now + (creatureRoot:GetAttribute("AttackRecovery") or 0.65))
		elseif phase == "Recover" and now >= endsAt then
			creatureRoot:SetAttribute("AttackPhase", "Idle")
			creatureRoot:SetAttribute("AttackReadyAt", now + (creatureRoot:GetAttribute("AttackCooldown") or 2.2))
		end
	end
end

local function applyDefeatAndPlayerDeath()
	if not RunService:IsServer() then return end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			local health = root:GetAttribute("HuntHealth")
			if type(health) == "number" and health <= 0 then
				humanoid.Health = 0
			end
		end
	end

	local creatures = Workspace:FindFirstChild("HuntCreatures")
	if creatures == nil then return end
	for _, instance in creatures:GetChildren() do
		if not instance:IsA("Model") then continue end
		local creatureRoot = instance.PrimaryPart
		if creatureRoot == nil or creatureRoot:GetAttribute("Defeated") ~= true then continue end
		if creatureRoot:GetAttribute("Rewarded") == true then continue end
		creatureRoot:SetAttribute("Rewarded", true)
		local userId = creatureRoot:GetAttribute("LastHitUserId")
		local winner: Player? = nil
		for _, player in Players:GetPlayers() do
			if player.UserId == userId then winner = player break end
		end
		if winner and profileService then
			profileService.RecordHunt(winner, tostring(instance:GetAttribute("CreatureId")))
			profileService.GrantCrowns(winner, instance:GetAttribute("RewardCrowns") or 20)
			local rewardMaterial = instance:GetAttribute("RewardMaterial")
			if type(rewardMaterial) == "string" then
				profileService.GrantMaterial(winner, rewardMaterial, instance:GetAttribute("RewardCount") or 2)
			end
			profileService.GrantInsight(winner, instance:GetAttribute("RewardInsight") or 5)
		end
		instance:Destroy()
	end
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, context: Instance, deltaTime: number)
	simulatePlayer(player, humanoid, root, context, deltaTime)
end

function group.Simulate(deltaTime: number)
	simulateCreatureAttacks()
end

function group.Start()
	if RunService:IsServer() then
		profileService = require(game:GetService("ServerScriptService").HuntEverything.Services.PlayerDataService.ProfileService)
		RunService.PostSimulation:Connect(applyDefeatAndPlayerDeath)
	end
end

return group