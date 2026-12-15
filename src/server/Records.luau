--!strict
-- Hub board leaderboards (docs/GDD.md §2): top ten per tab, ranked descending, equal scores share a rank.
-- Tabs: kitchen points and desk points per team size, then mean RevPAR per hotel. One OrderedDataStore per tab,
-- keyed "User_<UserId>", keeping each player's best. Personal bests live in the player's profile (Store).
-- In Studio, ServerScriptService.RPGame_StoreMode = "memory" | "fail" swaps in a test backend, as Store does.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local UserService = game:GetService("UserService")

local Net = require(ReplicatedStorage.Shared.Net)

local Records = {}

export type Tab = { key: string, title: string, unit: string }

-- Order is the board's tab order. Later jobs append their tabs with Records.AddTab.
local tabs: { Tab } = {
	{ key = "FrontDesk_1", title = "Front Desk · solo", unit = "pts" },
	{ key = "FrontDesk_2", title = "Front Desk · team of 2", unit = "pts" },
	{ key = "FrontDesk_3", title = "Front Desk · team of 3", unit = "pts" },
}

function Records.AddTab(tab: Tab)
	table.insert(tabs, tab)
end

local mode = if RunService:IsStudio() then ServerScriptService:GetAttribute("RPGame_StoreMode") else nil
if mode == nil and RunService:IsStudio() and game.PlaceId == 0 then
	mode = "memory" -- unpublished places cannot reach DataStores
end
local memory: { [string]: { [string]: number } } = {}
local names: { [number]: string } = {}
local cache: { [string]: { { rank: number, name: string, score: number } } } = {}

local function store(key: string): any
	return DataStoreService:GetOrderedDataStore("Board_" .. key)
end

local function writeBest(key: string, userId: number, score: number)
	local k = "User_" .. userId
	if mode == "memory" then
		memory[key] = memory[key] or {}
		memory[key][k] = math.max(memory[key][k] or 0, score)
		return
	elseif mode == "fail" then
		error("simulated DataStore outage")
	end
	store(key):UpdateAsync(k, function(old): (any, any)
		if type(old) == "number" and old >= score then
			return nil, nil
		end
		return score, { userId }
	end)
end

local function readTop(key: string): { { userId: number, score: number } }
	local out = {}
	if mode == "memory" then
		for k, v in (memory[key] or {}) :: { [string]: number } do
			table.insert(out, { userId = tonumber(k:sub(6)) :: number, score = v })
		end
		table.sort(out, function(a, b)
			return a.score > b.score
		end)
		while #out > 10 do
			table.remove(out)
		end
		return out
	elseif mode == "fail" then
		error("simulated DataStore outage")
	end
	local page = store(key):GetSortedAsync(false, 10):GetCurrentPage()
	for _, entry in page do
		table.insert(out, { userId = tonumber(entry.key:sub(6)) :: number, score = entry.value })
	end
	return out
end

local function resolveNames(ids: { number })
	local missing = {}
	for _, id in ids do
		if not names[id] then
			local p = Players:GetPlayerByUserId(id)
			if p then
				names[id] = p.DisplayName
			elseif id > 0 then
				table.insert(missing, id)
			else
				names[id] = "Studio tester"
			end
		end
	end
	if #missing > 0 then
		local ok, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(missing)
		end)
		if ok then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
	end
end

-- Ranks rows: equal scores share a rank ("1, 2, 2, 4").
function Records.Rank(rows: { { userId: number, score: number } }): { { rank: number, name: string, score: number } }
	local out = {}
	for i, row in rows do
		local rank = if i > 1 and row.score == rows[i - 1].score then out[i - 1].rank else i
		table.insert(out, { rank = rank, name = names[row.userId] or "Player", score = row.score })
	end
	return out
end

local function payload()
	local list = {}
	for _, tab in tabs do
		table.insert(list, { key = tab.key, title = tab.title, unit = tab.unit, rows = cache[tab.key] or {} })
	end
	return list
end

local refreshing = false
function Records.Refresh()
	if refreshing then
		return
	end
	refreshing = true
	for _, tab in tabs do
		local ok, rows = pcall(readTop, tab.key)
		if ok then
			local ids = {}
			for _, r in rows do
				table.insert(ids, r.userId)
			end
			resolveNames(ids)
			cache[tab.key] = Records.Rank(rows)
		end
	end
	refreshing = false
	Net.Event("Records"):FireAllClients(payload())
end

function Records.Submit(player: Player, key: string, score: number)
	names[player.UserId] = player.DisplayName
	task.spawn(function()
		for attempt = 1, 3 do
			local ok, err = pcall(function()
				writeBest(key, player.UserId, score)
			end)
			if ok then
				break
			end
			warn(`[Records] {key} write failed: {err}`)
			task.wait(attempt * 2)
		end
		Records.Refresh()
	end)
end

function Records.Init()
	Players.PlayerAdded:Connect(function(player)
		task.wait(2)
		Net.Event("Records"):FireClient(player, payload())
	end)
	task.spawn(function()
		while true do
			Records.Refresh()
			task.wait(60)
		end
	end)
end

return Records
