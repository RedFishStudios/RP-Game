--@localscript
--!strict
-- Client entry point. Lync: --@localscript makes StarterPlayerScripts.Client a LocalScript; the files next
-- to this one become its child ModuleScripts. The client only presents server state and sends intents.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local Hud = require(script.Ui.Hud)
local LobbyCard = require(script.Ui.LobbyCard)
local Menu = require(script.Ui.Menu)
local Panel = require(script.Ui.Panel)
local Reports = require(script.Ui.Reports)
local RevenueDesk = require(script.Ui.RevenueDesk)
local ShopCard = require(script.Ui.ShopCard)
local TicketRail = require(script.Ui.TicketRail)
local WorldFx = require(script.WorldFx)

local gui = Instance.new("ScreenGui")
gui.Name = "RPGame"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

Hud.Mount(gui, Menu.Open)
Menu.Mount(gui)
LobbyCard.Mount(gui)
ShopCard.Mount(gui)
Panel.Mount(gui)
Reports.Mount(gui)
TicketRail.Mount(gui)
RevenueDesk.Mount(gui)
WorldFx.Start()

Net.Event("Toast").OnClientEvent:Connect(Hud.Toast)
Net.Event("OpenPanel").OnClientEvent:Connect(Panel.Open)
Net.Event("ClosePanel").OnClientEvent:Connect(Panel.Close)
Net.Event("DaySheet").OnClientEvent:Connect(function(sheet)
	Panel.Close()
	Reports.DaySheet(sheet)
end)
Net.Event("FinalReport").OnClientEvent:Connect(function(report)
	Panel.Close()
	Reports.Final(report)
end)
Net.Event("Say").OnClientEvent:Connect(WorldFx.Say)
Net.Event("Records").OnClientEvent:Connect(WorldFx.SetRecords)
Net.Event("ShopCard").OnClientEvent:Connect(ShopCard.Show)
Net.Event("Lobby").OnClientEvent:Connect(LobbyCard.Show)
Net.Event("RevenueState").OnClientEvent:Connect(RevenueDesk.Show)

-- Close any job UI when the player is sent back to campus.
Players.LocalPlayer:GetAttributeChangedSignal("Room"):Connect(function()
	if Players.LocalPlayer:GetAttribute("Room") == "Campus" then
		Panel.Close()
		Reports.CloseAll()
		RevenueDesk.Show(nil)
	else
		Menu.Close()
		ShopCard.Close()
		LobbyCard.Show(nil)
	end
end)

-- Main menu on join, once the server has set up the player.
task.spawn(function()
	local player = Players.LocalPlayer
	while player:GetAttribute("Room") == nil do
		player:GetAttributeChangedSignal("Room"):Wait()
	end
	Menu.Open()
end)
