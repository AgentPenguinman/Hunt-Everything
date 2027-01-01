--!strict
-- Server-owned capture challenge. Client reports only a pressed CaptureAction; all state and rewards are validated here.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local profileService = require(script.Parent.PlayerDataService.ProfileService)
local habitatService = require(script.Parent.HabitatService)
local service = {}
local sessions: {[Player]: any} = {}
local lastInputSerial: {[Player]: number} = {}
local lastHandledAt: {[Player]: number} = {}
local started = false
local RANGE = 18
local DEVICE_ID = "BasicCapsule"

local remotes = ReplicatedStorage:WaitForChild("HuntEverything"):FindFirstChild("Remotes")
if remotes == nil then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage.HuntEverything
end
local remote = remotes:FindFirstChild("CaptureRemote")
if remote == nil then
	remote = Instance.new("RemoteEvent")
	remote.Name = "CaptureRemote"
	remote.Parent = remotes
end
assert(remote:IsA("RemoteEvent"), "CaptureRemote must be a RemoteEvent")

local function profileReady(player: Player): boolean
	local profile = player:FindFirstChild("HuntProfile")
	return profile ~= nil and profile:GetAttribute("Ready") == true
end

local function getNearestWeakened(player: Player): Model?
	local character = player.Character
	local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
	local creatures = Workspace:FindFirstChild("HuntCreatures")
	if playerRoot == nil or not playerRoot:IsA("BasePart") or creatures == nil then return nil end
	local best: Model? = nil
	local bestDistance = RANGE
	for _, child in creatures:GetChildren() do
		if not child:IsA("Model") or child:GetAttribute("EncounterState") ~= "Weakened" then continue end
		local root = child.PrimaryPart
		if root == nil or root:GetAttribute("Defeated") == true then continue end
		local health = root:GetAttribute("CreatureHealth")
		local threshold = root:GetAttribute("CaptureThreshold") or 0
		if type(health) ~= "number" or health <= 0 or health > threshold then continue end
		local lockedBy = child:GetAttribute("CaptureLockedBy") or 0
		if lockedBy ~= 0 and lockedBy ~= player.UserId then continue end
		local distance = (root.Position - playerRoot.Position).Magnitude
		if distance <= bestDistance then
			best = child
			bestDistance = distance
		end
	end
	return best
end

local function unlockAndRecover(session: any)
	local model = session.Model
	if model == nil or model.Parent == nil then return end
	if model:GetAttribute("CaptureLockedBy") == session.UserId then
		model:SetAttribute("CaptureLockedBy", 0)
	end
	if model:GetAttribute("EncounterState") == "Weakened" and model.PrimaryPart then
		local root = model.PrimaryPart
		local health = root:GetAttribute("CreatureHealth") or 1
		local maximum = root:GetAttribute("CreatureMaxHealth") or 60
		local threshold = root:GetAttribute("CaptureThreshold") or 20
		root:SetAttribute("CreatureHealth", math.min(maximum, math.max(health, threshold + 6)))
		root:SetAttribute("AttackPhase", "Recover")
		root:SetAttribute("AttackEndsAt", time() + 0.6)
		root:SetAttribute("AttackReadyAt", time() + 1.6)
		model:SetAttribute("EncounterState", "Active")
	end
end

local function resolve(player: Player, session: any, success: boolean, message: string)
	if sessions[player] ~= session or session.Resolved then return end
	session.Resolved = true
	sessions[player] = nil
	local model = session.Model
	local validTarget = model ~= nil
		and model.Parent == Workspace:FindFirstChild("HuntCreatures")
		and model:GetAttribute("CaptureLockedBy") == player.UserId
		and model:GetAttribute("EncounterState") == "Weakened"
		and model.PrimaryPart ~= nil
	local character = player.Character
	local playerRoot = character and character:FindFirstChild("HumanoidRootPart")
	if validTarget and playerRoot and playerRoot:IsA("BasePart") then
		validTarget = (model.PrimaryPart.Position - playerRoot.Position).Magnitude <= RANGE + 2
	else
		validTarget = false
	end

	if success and validTarget and profileReady(player) then
		local spent, spendError = profileService.ConsumeCaptureDevice(player, DEVICE_ID, 1)
		if spent then
			local creatureId = model:GetAttribute("CreatureId")
			local added, recordOrError = profileService.AddOwnedCreature(player, tostring(creatureId), "None")
			if added then
				profileService.RecordHunt(player, tostring(creatureId))
				profileService.GrantCrowns(player, model:GetAttribute("RewardCrowns") or 20)
				profileService.GrantInsight(player, model:GetAttribute("RewardInsight") or 5)
				local rewardMaterial = model:GetAttribute("RewardMaterial")
				if type(rewardMaterial) == "string" then
					profileService.GrantMaterial(player, rewardMaterial, model:GetAttribute("RewardCount") or 2)
				end
				habitatService.PlaceCapturedCreature(player, recordOrError)
				model:SetAttribute("CaptureLockedBy", 0)
				model:SetAttribute("EncounterState", "Captured")
				remote:FireClient(player, "Result", true, "Captured " .. tostring(model:GetAttribute("DisplayName")) .. "!", recordOrError)
				model:Destroy()
				return
			end
			message = tostring(recordOrError)
		else
			message = spendError or "Could not use a capsule."
		end
	end
	unlockAndRecover(session)
	remote:FireClient(player, "Result", false, message)
end

local function beginCapture(player: Player)
	if not profileReady(player) then
		remote:FireClient(player, "Notice", "Your expedition profile is still loading.")
		return
	end
	local existing = sessions[player]
	if existing then
		remote:FireClient(player, "Notice", "Finish the current capsule challenge.")
		return
	end
	local model = getNearestWeakened(player)
	if model == nil then
		remote:FireClient(player, "Notice", "Weaken a nearby creature before using a capsule.")
		return
	end
	if profileService.GetCaptureDeviceCount(player, DEVICE_ID) < 1 then
		remote:FireClient(player, "Notice", "You are out of Basic Capsules.")
		return
	end
		local now = Workspace:GetServerTimeNow()
		local targetAt = now + 1.35
	local session = {
		UserId = player.UserId,
		Model = model,
		Nonce = HttpService:GenerateGUID(false),
		TargetAt = targetAt,
		Window = model:GetAttribute("CaptureWindow") or 0.30,
		Deadline = targetAt + 0.5,
		Resolved = false,
	}
	model:SetAttribute("CaptureLockedBy", player.UserId)
	sessions[player] = session
	remote:FireClient(player, "ChallengeStart", session.Nonce, now, targetAt, session.Window, 2.5, tostring(model:GetAttribute("DisplayName") or "Creature"))
	task.delay(math.max(0.2, session.Deadline - Workspace:GetServerTimeNow() + 0.2), function()
		if sessions[player] == session then
			resolve(player, session, false, "The creature broke free. Weaken it and try again.")
		end
	end)
end

local function submitCapture(player: Player)
	local session = sessions[player]
	if session == nil then
		beginCapture(player)
		return
	end
	local now = Workspace:GetServerTimeNow()
	local success = math.abs(now - session.TargetAt) <= session.Window
	resolve(player, session, success, if success then "Capture successful." else "The capsule missed. Weaken the creature and try again.")
end

local function handleInput(player: Player)
	local now = time()
	if now - (lastHandledAt[player] or 0) < 0.16 then return end
	lastHandledAt[player] = now
	if sessions[player] then
		submitCapture(player)
	else
		beginCapture(player)
	end
end

function service.Start()
	if started then return end
	started = true
	Players.PlayerRemoving:Connect(function(player)
		local session = sessions[player]
		if session then
			unlockAndRecover(session)
			sessions[player] = nil
		end
		lastInputSerial[player] = nil
		lastHandledAt[player] = nil
	end)
	RunService.PostSimulation:Connect(function()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root == nil or not root:IsA("BasePart") then continue end
		local serial = root:GetAttribute("CaptureInputSerial") or 0
		local previous = lastInputSerial[player]
		if previous == nil then
			lastInputSerial[player] = serial
		elseif serial > previous then
			lastInputSerial[player] = serial
			handleInput(player)
		else
			lastInputSerial[player] = serial
		end
	end
end)
	print("[HuntEverything] Capture service started")
end

return service