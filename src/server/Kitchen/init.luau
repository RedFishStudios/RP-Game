--!strict
-- Kitchen job service (The Pass · H308): hands room copies to groups of 1–4 cooks, routes prompts to the
-- player's shift, settles Gold and records, and returns players to campus. Mirrors FrontDesk/init.luau.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(script.Parent.Economy)
local Jobs = require(script.Parent.Jobs)
local KitchenRoom = require(script.Parent.World.KitchenRoom)
local Net = require(ReplicatedStorage.Shared.Net)
local Records = require(script.Parent.Records)
local Shift = require(script.Shift)

type Copy = { refs: KitchenRoom.KitchenRefs, shift: any? }

local Kitchen = {}

Kitchen.MAX_PLAYERS = 4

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
		player:SetAttribute("JobLine", nil)
		player:SetAttribute("JobStatus", nil)
		teleport(player, hubArrival)
	end
end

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
	Jobs.NotifyReleased("Kitchen")
end

local function leave(player: Player, shift: any)
	shift:removePlayer(player)
	sendHome(player)
	if #shift.players == 0 then
		release(shift)
	end
end

function Kitchen.InShift(player: Player): boolean
	return shiftOf[player] ~= nil
end

function Kitchen.StartGroup(players: { Player }): boolean
	for _, copy in copies do
		if not copy.shift then
			local group = {}
			for i = 1, math.min(#players, Kitchen.MAX_PLAYERS) do
				table.insert(group, players[i])
			end
			local shift = Shift.new(copy.refs, group, {
				settle = function(p: Player, amount: number, receipt: string, teamSize: number, score: number)
					local key = `Kitchen_{teamSize}`
					local result = Economy.Settle(p, "Kitchen", amount, receipt, { key = key, score = score })
					if not result.duplicate then
						Records.Submit(p, key, score)
					end
					return result
				end,
				release = release,
			})
			copy.shift = shift
			for i, player in group do
				shiftOf[player] = shift
				player:SetAttribute("Room", "The Pass · H308")
				teleport(player, copy.refs.playerSpawn * CFrame.new((i - 2.5) * 3, 0, 0))
			end
			return true
		end
	end
	return false
end

-- Routes a prompt in a copy to that copy's shift, only for players working in it.
local function route(copy: Copy, prompt: ProximityPrompt, fn: (shift: any, player: Player) -> ())
	prompt.Triggered:Connect(function(player)
		local shift = copy.shift
		if shift and shiftOf[player] == shift then
			fn(shift, player)
		end
	end)
end

function Kitchen.Init(refsList: { KitchenRoom.KitchenRefs }, arrival: CFrame)
	hubArrival = arrival
	Records.AddTab({ key = "Kitchen_1", title = "The Pass · solo", unit = "pts" })
	Records.AddTab({ key = "Kitchen_2", title = "The Pass · team of 2", unit = "pts" })
	Records.AddTab({ key = "Kitchen_3", title = "The Pass · team of 3", unit = "pts" })
	Records.AddTab({ key = "Kitchen_4", title = "The Pass · team of 4", unit = "pts" })
	Jobs.Register("Kitchen", {
		maxPlayers = Kitchen.MAX_PLAYERS,
		start = Kitchen.StartGroup,
		inRound = Kitchen.InShift,
	})
	for _, refs in refsList do
		local copy: Copy = { refs = refs, shift = nil }
		table.insert(copies, copy)
		refs.entryPrompt.ActionText = "Return to campus"
		refs.entryPrompt.Triggered:Connect(function(player)
			local shift = copy.shift
			if shift and shiftOf[player] == shift then
				if shift.phase ~= "Final" then
					Net.Event("Toast"):FireClient(player, "You left mid-service — no Gold this time.", "bad")
				end
				leave(player, shift)
			else
				sendHome(player)
			end
		end)
		for name, station in refs.stations do
			for _, bin in station.bins do
				route(copy, bin.prompt, function(shift, player)
					shift:takeFromBin(player, name, bin.food)
				end)
			end
			for i, slot in station.slots do
				route(copy, slot.prompt, function(shift, player)
					shift:useSlot(player, name, i)
				end)
			end
		end
		for _, spot in refs.shelf do
			route(copy, spot.prompt, function(shift, player)
				shift:useShelf(player, spot.index)
			end)
		end
		for _, spot in refs.pass do
			route(copy, spot.prompt, function(shift, player)
				shift:usePass(player, spot.index)
			end)
		end
		-- Prompts stay off until a shift opens the room.
		Shift.setPromptsEnabled({ refs = refs, slotLabels = true }, false)
	end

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

return Kitchen
