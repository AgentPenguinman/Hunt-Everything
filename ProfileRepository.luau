--!strict
-- Per-player profile repository with leases. Studio uses an explicit session-only adapter;
-- live servers use DataStore UpdateAsync and User_<UserId> keys.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local schema = require(ReplicatedStorage.HuntEverything.Shared.Types.ProfileSchema)

local repository = {}
local STORE_NAME = "HuntEverythingProfiles_v1"
local LEASE_SECONDS = 120
local MAX_ATTEMPTS = 6
local studioMode = RunService:IsStudio()
local studioRecords: {[string]: any} = {}
local store = if studioMode then nil else DataStoreService:GetDataStore(STORE_NAME)

if studioMode then
	warn("[HuntEverything] Studio profile adapter is session-only; production DataStore is not accessed.")
end

local function keyFor(userId: number): string
	return "User_" .. tostring(userId)
end

local function isLeaseActive(record: any, sessionId: string, now: number): boolean
	return type(record) == "table"
		and type(record.SessionId) == "string"
		and record.SessionId ~= ""
		and record.SessionId ~= sessionId
		and type(record.LeaseExpiresAt) == "number"
		and record.LeaseExpiresAt > now
end

local function makeRecord(current: any, data: any, sessionId: string, userId: number, releasing: boolean)
	return {
		SchemaVersion = schema.VERSION,
		Data = schema.Normalize(data or (type(current) == "table" and current.Data or nil)),
		SessionId = if releasing then "" else sessionId,
		LeaseExpiresAt = if releasing then 0 else os.time() + LEASE_SECONDS,
		LastSavedAt = os.time(),
		UserIds = {userId},
	}
end

function repository.Acquire(userId: number, sessionId: string)
	local key = keyFor(userId)
	for attempt = 1, MAX_ATTEMPTS do
		local ok, result = pcall(function()
			if studioMode then
				local current = studioRecords[key]
				local now = os.time()
				if isLeaseActive(current, sessionId, now) then return nil end
				local nextRecord = makeRecord(current, current and current.Data, sessionId, userId, false)
				studioRecords[key] = nextRecord
				return nextRecord
			end
			return store:UpdateAsync(key, function(current)
				if isLeaseActive(current, sessionId, os.time()) then return nil end
				return makeRecord(current, current and current.Data, sessionId, userId, false), {userId}
			end)
		end)
		if ok and type(result) == "table" and result.SessionId == sessionId then
			return true, schema.Normalize(result.Data)
		end
		if not ok then
			warn("[HuntEverything] Profile acquire attempt failed for " .. key .. ": " .. tostring(result))
		end
		if attempt < MAX_ATTEMPTS then task.wait(math.min(0.25 * attempt, 1.5)) end
	end
	return false, nil, "Could not acquire profile session after retries."
end

function repository.Save(userId: number, sessionId: string, data: any, releasing: boolean)
	local key = keyFor(userId)
	for attempt = 1, MAX_ATTEMPTS do
		local ok, result = pcall(function()
			if studioMode then
				local current = studioRecords[key]
				if type(current) ~= "table" or current.SessionId ~= sessionId then return nil end
				local nextRecord = makeRecord(current, data, sessionId, userId, releasing)
				studioRecords[key] = nextRecord
				return nextRecord
			end
			return store:UpdateAsync(key, function(current)
				if type(current) ~= "table" or current.SessionId ~= sessionId then return nil end
				return makeRecord(current, data, sessionId, userId, releasing), {userId}
			end)
		end)
		if ok and type(result) == "table" and (releasing or result.SessionId == sessionId) then
			return true
		end
		if not ok then
			warn("[HuntEverything] Profile save attempt failed for " .. key .. ": " .. tostring(result))
		end
		if attempt < MAX_ATTEMPTS then task.wait(math.min(0.25 * attempt, 1.5)) end
	end
	return false, "Save failed or the profile lease was lost."
end

return table.freeze(repository)