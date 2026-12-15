--!strict
-- Job lobbies (docs/GDD.md §2 "Shared world contract"): players gather at an arch, a 10-second ready check runs
-- (the host can start immediately), then the group reserves a free room copy. If every copy is busy the lobby
-- waits in the hub with its queue position and a Cancel button. Nobody ever joins a live round.
-- Roblox party members (Player.PartyId) on campus are pulled into their host's lobby automatically.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local HubContent = require(ReplicatedStorage.Shared.Content.Hub)
local Jobs = require(script.Parent.Jobs)
local Net = require(ReplicatedStorage.Shared.Net)

local Lobby = {}

Lobby.READY_SECONDS = 10

type LobbyRec = {
	id: number,
	job: string,
	members: { Player }, -- members[1] is the host
	deadline: number,
	queued: boolean,
	queuedAt: number?,
	starting: boolean,
}

local lobbies: { LobbyRec } = {}
local nextId = 0
local lobbyEvent = Net.Event("Lobby")
local toast = Net.Event("Toast")

local function titleOf(job: string): string
	for _, a in HubContent.Arches do
		if a.job == job then
			return `{a.icon} {a.title}`
		end
	end
	return job
end

local function lobbyOf(player: Player): LobbyRec?
	for _, l in lobbies do
		if table.find(l.members, player) then
			return l
		end
	end
	return nil
end

function Lobby.Of(player: Player): any
	return lobbyOf(player)
end

local function queuePosition(l: LobbyRec): number
	local pos = 1
	for _, other in lobbies do
		if other ~= l and other.job == l.job and other.queued and (other.queuedAt or 0) < (l.queuedAt or 0) then
			pos += 1
		end
	end
	return pos
end

local function broadcast(l: LobbyRec)
	local job = Jobs.Get(l.job)
	local names = {}
	for _, m in l.members do
		table.insert(names, m.DisplayName)
	end
	for i, m in l.members do
		lobbyEvent:FireClient(m, {
			job = l.job,
			title = titleOf(l.job),
			members = names,
			max = if job then job.maxPlayers else 1,
			isHost = i == 1,
			deadline = l.deadline,
			serverNow = workspace:GetServerTimeNow(),
			queued = l.queued,
			position = if l.queued then queuePosition(l) else nil,
		})
	end
end

local function remove(l: LobbyRec)
	local i = table.find(lobbies, l)
	if i then
		table.remove(lobbies, i)
	end
	-- Queue positions of the lobbies behind it changed.
	for _, other in lobbies do
		if other.queued and other.job == l.job then
			broadcast(other)
		end
	end
end

local function tryStart(l: LobbyRec)
	if l.starting or not table.find(lobbies, l) then
		return
	end
	local job = Jobs.Get(l.job)
	if not job then
		return
	end
	-- Drop anyone who left the server or the campus in the meantime.
	for i = #l.members, 1, -1 do
		local m = l.members[i]
		if not m.Parent or m:GetAttribute("Room") ~= "Campus" or Jobs.InAnyRound(m) then
			table.remove(l.members, i)
		end
	end
	if #l.members == 0 then
		remove(l)
		return
	end
	l.starting = true
	local members = table.clone(l.members)
	local ok = job.start(members)
	l.starting = false
	if ok then
		remove(l)
		for _, m in members do
			lobbyEvent:FireClient(m, nil)
		end
	else
		if not l.queued then
			l.queued = true
			l.queuedAt = os.clock()
		end
		broadcast(l)
	end
end

-- Opens or joins a lobby for `job`. mode "solo" starts at once; "group" joins an open lobby or hosts a new one.
function Lobby.Enter(player: Player, job: string, mode: string): boolean
	local spec = Jobs.Get(job)
	if not spec or player:GetAttribute("Room") ~= "Campus" or Jobs.InAnyRound(player) then
		return false
	end
	local current = lobbyOf(player)
	if current then
		broadcast(current)
		return false
	end
	if mode == "group" then
		for _, l in lobbies do
			if l.job == job and not l.queued and not l.starting and #l.members < spec.maxPlayers then
				table.insert(l.members, player)
				broadcast(l)
				toast:FireClient(l.members[1], `{player.DisplayName} joined your lobby.`, "good")
				if #l.members >= spec.maxPlayers then
					tryStart(l)
				end
				return true
			end
		end
	end
	nextId += 1
	local l: LobbyRec = {
		id = nextId,
		job = job,
		members = { player },
		deadline = workspace:GetServerTimeNow() + Lobby.READY_SECONDS,
		queued = false,
		starting = false,
	}
	table.insert(lobbies, l)
	if mode == "solo" then
		tryStart(l)
		return true
	end
	-- Pull in the host's Roblox party members who are free on campus.
	if player.PartyId ~= "" then
		local ok, partyPlayers = pcall(function()
			return SocialService:GetPlayersByPartyId(player.PartyId)
		end)
		if ok then
			for _, p in partyPlayers do
				if
					p ~= player
					and #l.members < spec.maxPlayers
					and p:GetAttribute("Room") == "Campus"
					and not lobbyOf(p)
					and not Jobs.InAnyRound(p)
				then
					table.insert(l.members, p)
				end
			end
		end
	end
	broadcast(l)
	return true
end

function Lobby.Action(player: Player, action: string)
	local l = lobbyOf(player)
	if not l then
		return
	end
	if action == "start" and l.members[1] == player and not l.queued then
		tryStart(l)
	elseif action == "leave" then
		table.remove(l.members, table.find(l.members, player) :: number)
		lobbyEvent:FireClient(player, nil)
		if #l.members == 0 then
			remove(l)
		else
			broadcast(l)
		end
	end
end

function Lobby.Init()
	Net.Event("LobbyAction").OnServerEvent:Connect(function(player, action)
		if typeof(action) == "string" then
			Lobby.Action(player, action)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		Lobby.Action(player, "leave")
	end)
	-- A copy freed up: start the longest-waiting queued lobby for that job.
	Jobs.Released:Connect(function(job)
		local first: LobbyRec? = nil
		for _, l in lobbies do
			if l.job == job and l.queued and (not first or (l.queuedAt or 0) < (first.queuedAt or 0)) then
				first = l
			end
		end
		if first then
			tryStart(first)
		end
	end)
	-- Ready-check timer.
	task.spawn(function()
		while true do
			task.wait(0.25)
			local t = workspace:GetServerTimeNow()
			for _, l in table.clone(lobbies) do
				if not l.queued and not l.starting and t >= l.deadline then
					tryStart(l)
				end
			end
		end
	end)
end

return Lobby
