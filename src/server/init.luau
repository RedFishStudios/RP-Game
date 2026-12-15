--@script
--!strict
-- Server entry point. Lync: --@script makes ServerScriptService.Server a server Script; the files next to this
-- one become its child ModuleScripts. Boot order: world → players → jobs → hub.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net")) -- creates the RemoteEvents
local Economy = require(script.Economy)
local FrontDesk = require(script.FrontDesk)
local Hub = require(script.Hub)
local World = require(script.World)

local refs = World.Build()

local function onCharacter(character: Model)
	World.SetCollisionGroup(character, World.Groups.Players)
	character.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = World.Groups.Players
		end
	end)
end

local function onPlayer(player: Player)
	Economy.Setup(player)
	player:SetAttribute("Room", "Campus")
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	onPlayer(p)
end

FrontDesk.Init(refs.frontDesks, refs.hub.arrival)
Hub.Init(refs.hub)

print("[RP Game] server ready")
