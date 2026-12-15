--!strict
-- Front Desk job service: hands out room copies to a group (1–3 players, one desk each), routes remote calls to
-- the player's shift, settles Gold and records, and returns players to campus.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(script.Parent.Economy)
local FrontDeskRoom = require(script.Parent.World.FrontDeskRoom)
local Jobs = require(script.Parent.Jobs)
local Net = require(ReplicatedStorage.Shared.Net)
local Records = require(script.Parent.Records)
local Shift = require(script.Shift)

type Copy = { refs: FrontDeskRoom.FrontDeskRefs, shift: any? }

local FrontDesk = {}

FrontDesk.MAX_PLAYERS = 3

local copies: { Copy } = {}
local shiftOf: { [Player]: any } = {}
local hubArrival: CFrame = CFrame.new(40, 3, -7)

local function teleport(player: Player, cf: CFrame)
	local character = player.Character
	if character then
		character:PivotTo(cf)
	end
end

local function sendHome(player: Player)
	shiftOf[player] = nil
	if player.Parent then
		player:SetAttribute("Room", "Campus")
		teleport(player, hubArrival)
	end
end

-- Ends the shift for everyone and frees the copy.
local function release(shift: any)
	for _, copy in copies do
		if copy.shift == shift then
			copy.shift = nil
		end
	end
	for _, player in table.clone(shift.players) :: { Player } do
		if shiftOf[player] == shift then
			sendHome(player)
		end
	end
	shift:close()
	Jobs.NotifyReleased("FrontDesk")
end

-- One player leaves (door, disconnect). The round goes on for the rest; an empty round is closed.
local function leave(player: Player, shift: any)
	shift:removePlayer(player)
	sendHome(player)
	if #shift.players == 0 then
		release(shift)
	end
end

function FrontDesk.InShift(player: Player): boolean
	return shiftOf[player] ~= nil
end

function FrontDesk.StartGroup(players: { Player }): boolean
	for _, copy in copies do
		if not copy.shift then
			local group = {}
			for i = 1, math.min(#players, FrontDesk.MAX_PLAYERS) do
				table.insert(group, players[i])
			end
			local shift = Shift.new(copy.refs, group, {
				settle = function(p: Player, amount: number, receipt: string, teamSize: number, points: number)
					local key = `FrontDesk_{teamSize}`
					local result = Economy.Settle(p, "FrontDesk", amount, receipt, { key = key, score = points })
					if not result.duplicate then
						Records.Submit(p, key, points)
					end
					return result
				end,
				release = release,
			})
			copy.shift = shift
			for i, player in group do
				shiftOf[player] = shift
				player:SetAttribute("Room", "Front Desk · H202 + H307")
				-- Spread the team out a little at the entrance.
				teleport(player, copy.refs.playerSpawn * CFrame.new((i - 2) * 4, 0, 0))
			end
			return true
		end
	end
	return false
end

function FrontDesk.Init(refsList: { FrontDeskRoom.FrontDeskRefs }, arrival: CFrame)
	hubArrival = arrival
	Jobs.Register("FrontDesk", {
		maxPlayers = FrontDesk.MAX_PLAYERS,
		start = FrontDesk.StartGroup,
		inRound = FrontDesk.InShift,
	})
	for _, refs in refsList do
		local copy: Copy = { refs = refs, shift = nil }
		table.insert(copies, copy)
		refs.entryPrompt.Triggered:Connect(function(player)
			local shift = copy.shift
			if shift and shiftOf[player] == shift then
				if shift.phase ~= "Final" then
					Net.Event("Toast"):FireClient(player, "You left mid-shift — no Gold this time.", "bad")
				end
				leave(player, shift)
			else
				sendHome(player)
			end
		end)
	end

	Net.Event("Choose").OnServerEvent:Connect(function(player, token, index)
		local shift = shiftOf[player]
		if shift then
			shift:choose(player, token, index)
		end
	end)
	Net.Event("Ack").OnServerEvent:Connect(function(player, kind)
		local shift = shiftOf[player]
		if shift and kind == "DaySheet" then
			shift:ack(player)
		end
	end)
	Net.Event("ReturnToCampus").OnServerEvent:Connect(function(player)
		local shift = shiftOf[player]
		if shift and shift.phase == "Final" then
			leave(player, shift)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local shift = shiftOf[player]
		if shift then
			leave(player, shift)
		end
	end)
end

return FrontDesk
