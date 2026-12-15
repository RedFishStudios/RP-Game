--!strict
-- Player profiles saved by UserId (docs/GDD.md §2 "Persist Gold, three completion stamps…").
--
-- • Key "User_<UserId>" in the "Profiles_v1" store (Roblox's RTBF pattern), UserIds passed with each write.
-- • Load retries; if it still fails the profile is marked unavailable: the player can play, but nothing is
--   saved and spending is blocked. A failed load is never replaced by an empty save.
-- • Saves happen on settlement and purchase (and on leave), retry transient failures, and publish their state
--   to the client as the player attribute SaveStatus: "ok" | "saving" | "pending" | "unavailable".
--
-- Backends: the real DataStore, or in Studio an in-memory store ("memory") or a store that always fails
-- ("fail") for testing. Pick one with the ServerScriptService attribute RPGame_StoreMode before a playtest.
-- An unpublished place (PlaceId 0) cannot reach DataStores, so Studio defaults to "memory" there.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Store = {}

export type Profile = {
	v: number,
	gold: number,
	stamps: { [string]: boolean },
	slam: boolean,
	owned: { [string]: boolean },
	equipped: { [string]: string }, -- slot -> item id
	bests: { [string]: number }, -- record key -> best score
	receipts: { string }, -- most recent settlement receipts, newest last
}

local MAX_RECEIPTS = 30
local RETRIES = 3

local function blank(): Profile
	return { v = 1, gold = 0, stamps = {}, slam = false, owned = {}, equipped = {}, bests = {}, receipts = {} }
end

-- Fills fields missing from older saves.
local function migrate(data: any): Profile
	local p = blank()
	if type(data) == "table" then
		for k, v in data do
			(p :: any)[k] = v
		end
	end
	return p
end

type Backend = {
	name: string,
	update: (key: string, userId: number, fn: (old: any) -> any) -> any,
}

local function dataStoreBackend(): Backend
	local store = DataStoreService:GetDataStore("Profiles_v1")
	return {
		name = "datastore",
		update = function(key, userId, fn)
			return store:UpdateAsync(key, function(old)
				return fn(old), { userId }
			end)
		end,
	}
end

local memory: { [string]: any } = {}
local function memoryBackend(): Backend
	return {
		name = "memory",
		update = function(key, _userId, fn)
			local value = fn(memory[key])
			if value ~= nil then
				memory[key] = table.clone(value)
			end
			return memory[key]
		end,
	}
end

local function failingBackend(): Backend
	return {
		name = "fail",
		update = function()
			error("simulated DataStore outage")
		end,
	}
end

local backend: Backend
do
	local mode = ServerScriptService:GetAttribute("RPGame_StoreMode")
	if mode == nil and RunService:IsStudio() and game.PlaceId == 0 then
		mode = "memory"
	end
	if RunService:IsStudio() and mode == "memory" then
		backend = memoryBackend()
	elseif RunService:IsStudio() and mode == "fail" then
		backend = failingBackend()
	else
		backend = dataStoreBackend()
	end
end

type Session = { profile: Profile, available: boolean, dirty: boolean, saving: boolean }
local sessions: { [Player]: Session } = {}
local loaded = Instance.new("BindableEvent")

Store.Loaded = loaded.Event -- (player, profile, available)

local function setStatus(player: Player, status: string)
	if player.Parent then
		player:SetAttribute("SaveStatus", status)
	end
end

local function keyFor(player: Player): string
	return "User_" .. player.UserId
end

function Store.Backend(): string
	return backend.name
end

function Store.Get(player: Player): Profile?
	local s = sessions[player]
	return s and s.profile
end

function Store.Available(player: Player): boolean
	local s = sessions[player]
	return s ~= nil and s.available
end

function Store.Load(player: Player)
	local data, ok, err = nil, false, nil
	for attempt = 1, RETRIES do
		ok, err = pcall(function()
			-- Read through UpdateAsync returning nil: no write happens, and we get the latest value.
			data = backend.update(keyFor(player), player.UserId, function(old)
				data = old
				return nil
			end)
		end)
		if ok then
			break
		end
		task.wait(attempt)
	end
	if not player.Parent then
		return
	end
	local session: Session = { profile = migrate(data), available = ok, dirty = false, saving = false }
	sessions[player] = session
	if not ok then
		warn(`[Store] load failed for {player.UserId} ({backend.name}): {err}`)
	end
	setStatus(player, if ok then "ok" else "unavailable")
	loaded:Fire(player, session.profile, ok)
end

-- Writes the current profile. The UpdateAsync callback merges receipts so a write from an older server can
-- never drop a settlement recorded elsewhere. Returns true once saved.
function Store.Save(player: Player): boolean
	local s = sessions[player]
	if not s or not s.available then
		return false
	end
	if s.saving then
		s.dirty = true
		return false
	end
	s.saving = true
	setStatus(player, "saving")
	local saved = false
	repeat
		s.dirty = false
		local snapshot = table.clone(s.profile)
		for attempt = 1, RETRIES do
			local ok, err = pcall(function()
				backend.update(keyFor(player), player.UserId, function(old)
					local merged = snapshot
					if type(old) == "table" and type(old.receipts) == "table" then
						local seen = {}
						for _, r in merged.receipts do
							seen[r] = true
						end
						for _, r in old.receipts do
							if not seen[r] then
								table.insert(merged.receipts, 1, r)
							end
						end
						while #merged.receipts > MAX_RECEIPTS do
							table.remove(merged.receipts, 1)
						end
					end
					return merged
				end)
			end)
			if ok then
				saved = true
				break
			end
			saved = false
			warn(`[Store] save attempt {attempt} failed for {player.UserId}: {err}`)
			task.wait(attempt)
		end
	until not s.dirty or not saved
	s.saving = false
	setStatus(player, if saved then "ok" else "pending")
	return saved
end

-- Records a receipt; returns false if it was already settled (duplicate confirmation).
function Store.Claim(player: Player, receipt: string): boolean
	local s = sessions[player]
	if not s then
		return false
	end
	if table.find(s.profile.receipts, receipt) then
		return false
	end
	table.insert(s.profile.receipts, receipt)
	while #s.profile.receipts > MAX_RECEIPTS do
		table.remove(s.profile.receipts, 1)
	end
	return true
end

-- Retries "pending" saves in the background.
task.spawn(function()
	while true do
		task.wait(15)
		for player, s in sessions do
			if s.available and player:GetAttribute("SaveStatus") == "pending" then
				task.spawn(Store.Save, player)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local s = sessions[player]
	if s then
		if s.available then
			Store.Save(player)
		end
		sessions[player] = nil
	end
end)

game:BindToClose(function()
	local pending = 0
	for player, s in sessions do
		if s.available then
			pending += 1
			task.spawn(function()
				Store.Save(player)
				pending -= 1
			end)
		end
	end
	local deadline = os.clock() + 25
	while pending > 0 and os.clock() < deadline do
		task.wait(0.2)
	end
end)

return Store
