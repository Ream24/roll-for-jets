--!strict
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Profiles = require(script.Parent.Profiles)
type Profile = Profiles.Profile

local Store = {}
local LOCK_TIMEOUT = 30 * 60
local ATTEMPTS = 4
local memory: { [number]: Profile } = {}
local offline = false
local studio = RunService:IsStudio()

local function useMemory()
	if not offline then
		offline = true
		warn("[Data] Studio DataStores unavailable. Progress stays in this server only.")
	end
end

local function unavailable(message: string): boolean
	local reason = string.lower(message)
	return studio
		and (
			string.find(reason, "studio access") ~= nil
			or string.find(reason, "api access") ~= nil
			or string.find(reason, "accessforbidden") ~= nil
			or string.find(reason, "publish this place") ~= nil
			or string.find(reason, "studioaccesstoapisnotallowed") ~= nil
		)
end

-- A token distinguishes rapid rejoins within one JobId, including Studio's empty JobId.
-- Repeat the ownership check inside every UpdateAsync callback, even on retries.
local function update(userId: number, token: string, snapshot: Profile?, release: boolean): (Profile?, string?)
	local loading = snapshot == nil
	local failure = "store unavailable"
	for attempt = 1, ATTEMPTS do
		if loading and offline then
			return Profiles.read(memory[userId]), "memory"
		end
		local reason = "invalid record"
		local ok, result = pcall(function()
			local store = DataStoreService:GetDataStore("PlayerData_v1")
			return store:UpdateAsync("u_" .. userId, function(old: any)
				reason = "invalid record"
				if old ~= nil and (type(old) ~= "table" or type(old.Profile) ~= "table") then
					return nil
				end
				local lock = old and old.Lock
				local now = os.time()
				local owner = lock and type(lock) == "table" and lock.Token == token and lock.JobId == game.JobId
				if loading then
					if lock ~= nil and not owner then
						if type(lock) ~= "table" or type(lock.Timestamp) ~= "number" then
							return nil
						end
						if now - lock.Timestamp <= LOCK_TIMEOUT then
							reason = "session busy"
							return nil
						end
					end
				elseif not owner then
					reason = "lock lost"
					return nil
				end
				local data = snapshot or Profiles.read(if old then old.Profile else nil)
				if not data then
					return nil
				end
				return {
					Profile = data,
					Lock = if release then nil else { JobId = game.JobId, Token = token, Timestamp = now },
				}, { userId }
			end)
		end)
		if ok then
			if result then
				return result.Profile, nil
			end
			if reason ~= "session busy" then
				return nil, reason
			end
			failure = reason
		else
			failure = tostring(result)
			if loading and unavailable(failure) then
				useMemory()
				return Profiles.read(memory[userId]), "memory"
			end
		end
		if attempt < ATTEMPTS then
			task.wait(2 ^ (attempt - 1))
		end
	end
	return nil, failure
end

function Store.load(userId: number, token: string): (Profile?, string?)
	return update(userId, token, nil, false)
end

function Store.save(userId: number, token: string, data: Profile, inMemory: boolean, release: boolean): string?
	local snapshot = Profiles.snapshot(data)
	if inMemory then
		memory[userId] = snapshot
		return nil
	end
	local _, failure = update(userId, token, snapshot, release)
	return failure
end

return Store
