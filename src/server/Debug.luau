--!strict
-- Studio-only test hook. Creates ServerStorage.RPGameDebug (a BindableFunction) so MCP/command-bar code in the
-- Server DataModel can reach the live game's state. Never created in a live server.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Economy = require(script.Parent.Economy)
local Jobs = require(script.Parent.Jobs)
local Store = require(script.Parent.Store)

local Debug = {}

function Debug.Init()
	if not RunService:IsStudio() then
		return
	end
	local fn = Instance.new("BindableFunction")
	fn.Name = "RPGameDebug"
	local forceFull = false
	fn.OnInvoke = function(command: string, ...: any): any
		local args = { ... }
		local player = Players:GetPlayers()[1]
		if command == "grant" then
			local p = Store.Get(player)
			if p then
				p.gold += args[1]
				player:SetAttribute("Gold", p.gold)
			end
			return Economy.Gold(player)
		elseif command == "settle" then
			local r = Economy.Settle(player, args[1], args[2], args[3], args[4])
			return { amount = r.amount, slam = r.slam, balance = r.balance, duplicate = r.duplicate, best = r.best }
		elseif command == "profile" then
			local p = Store.Get(player)
			return if p then table.clone(p) else nil
		elseif command == "save" then
			return Store.Save(player)
		elseif command == "forceFull" then
			-- Makes every Front Desk copy look busy, to test the lobby queue.
			forceFull = args[1] == true
			if not forceFull then
				Jobs.NotifyReleased("FrontDesk")
			end
			return forceFull
		end
		return "unknown command"
	end
	fn.Parent = ServerStorage

	local job = Jobs.Get("FrontDesk")
	if job then
		local start = job.start
		job.start = function(players)
			if forceFull then
				return false
			end
			return start(players)
		end
	end
end

return Debug
