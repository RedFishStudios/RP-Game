--!strict
-- Front Desk job service: hands out room copies, routes remote calls to the player's shift, and returns
-- players to campus. Milestone 1 is solo (one player per copy); the shift already supports up to 3 desks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(script.Parent.Economy)
local FrontDeskRoom = require(script.Parent.World.FrontDeskRoom)
local Net = require(ReplicatedStorage.Shared.Net)
local Shift = require(script.Shift)

type Copy = { refs: FrontDeskRoom.FrontDeskRefs, shift: any? }

local FrontDesk = {}

local copies: { Copy } = {}
local shiftOf: { [Player]: any } = {}
local hubArrival: CFrame = CFrame.new(40, 3, -7)

local function teleport(player: Player, cf: CFrame)
	local character = player.Character
	if character then
		character:PivotTo(cf)
	end
end

local function release(shift: any)
	for _, copy in copies do
		if copy.shift == shift then
			copy.shift = nil
		end
	end
	for _, player in shift.players do
		if shiftOf[player] == shift then
			shiftOf[player] = nil
			if player.Parent then
				player:SetAttribute("Room", "Campus")
				teleport(player, hubArrival)
			end
		end
	end
	shift:close()
end

function FrontDesk.InShift(player: Player): boolean
	return shiftOf[player] ~= nil
end

function FrontDesk.Start(player: Player): boolean
	if shiftOf[player] then
		return false
	end
	for _, copy in copies do
		if not copy.shift then
			local shift = Shift.new(copy.refs, { player }, {
				settle = function(p: Player, amount: number, receipt: string)
					return Economy.Settle(p, "FrontDesk", amount, receipt)
				end,
				release = release,
			})
			copy.shift = shift
			shiftOf[player] = shift
			player:SetAttribute("Room", "Front Desk · H202 + H307")
			teleport(player, copy.refs.playerSpawn)
			return true
		end
	end
	Net.Event("Toast"):FireClient(player, "All front desks are busy — try again in a moment.", "bad")
	return false
end

function FrontDesk.Init(refsList: { FrontDeskRoom.FrontDeskRefs }, arrival: CFrame)
	hubArrival = arrival
	for _, refs in refsList do
		local copy: Copy = { refs = refs, shift = nil }
		table.insert(copies, copy)
		refs.entryPrompt.Triggered:Connect(function(player)
			local shift = copy.shift
			if shift and shiftOf[player] == shift then
				if shift.phase ~= "Final" then
					Net.Event("Toast"):FireClient(player, "You left mid-shift — no Gold this time.", "bad")
				end
				release(shift)
			else
				player:SetAttribute("Room", "Campus")
				teleport(player, hubArrival)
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
			release(shift)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local shift = shiftOf[player]
		if shift then
			release(shift)
		end
	end)
end

return FrontDesk
