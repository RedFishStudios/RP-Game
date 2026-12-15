--!strict
-- Hub atrium behaviour: arch prompts start jobs, the shop keeper and RP lecturer talk (GDD §3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FrontDesk = require(script.Parent.FrontDesk)
local HubContent = require(ReplicatedStorage.Shared.Content.Hub)
local HubWorld = require(script.Parent.World.Hub)
local Net = require(ReplicatedStorage.Shared.Net)
local Npc = require(script.Parent.Npc)

local Hub = {}

function Hub.Init(refs: HubWorld.HubRefs)
	for _, a in refs.arches do
		a.prompt.Triggered:Connect(function(player)
			if a.arch.job == "FrontDesk" then
				FrontDesk.Start(player)
			end
		end)
	end

	local keeper = Npc.Spawn({
		name = "HUB-KEEPER-01",
		look = {
			shirt = Color3.fromRGB(46, 125, 50),
			pants = Color3.fromRGB(30, 30, 36),
			skin = Color3.fromRGB(255, 214, 120),
		},
		cframe = refs.keeperSpot,
		parent = refs.room.model,
		anchored = true,
	})
	local tutor = Npc.Spawn({
		name = "HUB-TUTOR-01",
		look = {
			shirt = Color3.fromRGB(22, 48, 74),
			pants = Color3.fromRGB(22, 48, 74),
			skin = Color3.fromRGB(255, 214, 120),
			prop = "Clipboard",
		},
		cframe = refs.tutorSpot,
		parent = refs.room.model,
		anchored = true,
	})

	local say = Net.Event("Say")
	refs.keeperPrompt.Triggered:Connect(function(player)
		say:FireClient(player, keeper:FindFirstChild("Head"), HubContent.KeeperLine)
	end)
	refs.tutorPrompt.Triggered:Connect(function(player)
		say:FireClient(player, tutor:FindFirstChild("Head"), HubContent.TutorLine)
		Net.Event("Toast")
			:FireClient(player, "The R37 exhibit behind the lecturer explains each module and how to apply.", "")
	end)
end

return Hub
