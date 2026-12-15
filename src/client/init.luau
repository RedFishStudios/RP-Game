--@localscript
--!strict
-- Client entry point. Lync: --@localscript makes StarterPlayerScripts.Client a LocalScript; the files next
-- to this one become its child ModuleScripts. The client only presents server state and sends intents.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local Hud = require(script.Ui.Hud)
local Panel = require(script.Ui.Panel)
local Reports = require(script.Ui.Reports)
local WorldFx = require(script.WorldFx)

local gui = Instance.new("ScreenGui")
gui.Name = "RPGame"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

Hud.Mount(gui)
Panel.Mount(gui)
Reports.Mount(gui)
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

-- Close any job UI when the player is sent back to campus.
Players.LocalPlayer:GetAttributeChangedSignal("Room"):Connect(function()
	if Players.LocalPlayer:GetAttribute("Room") == "Campus" then
		Panel.Close()
		Reports.CloseAll()
	end
end)
