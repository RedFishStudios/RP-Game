--!strict
-- Hub atrium behaviour: arch prompts and the main menu open job lobbies; the shop keeper and RP lecturer talk
-- (GDD §3).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HubContent = require(ReplicatedStorage.Shared.Content.Hub)
local HubWorld = require(script.Parent.World.Hub)
local Lobby = require(script.Parent.Lobby)
local Net = require(ReplicatedStorage.Shared.Net)
local Npc = require(script.Parent.Npc)

local Hub = {}

-- Opens a job lobby for a player on campus. mode "solo" starts at once; "group" runs the ready check.
function Hub.StartJob(player: Player, job: string, mode: string): boolean
	if player:GetAttribute("Room") ~= "Campus" then
		return false
	end
	for _, arch in HubContent.Arches do
		if arch.job == job then
			if not arch.open then
				Net.Event("Toast"):FireClient(player, `{arch.title} opens soon — try the Front Desk.`, "")
				return false
			end
			return Lobby.Enter(player, job, mode)
		end
	end
	return false
end

function Hub.Init(refs: HubWorld.HubRefs)
	for _, a in refs.arches do
		a.prompt.Triggered:Connect(function(player)
			Hub.StartJob(player, a.arch.job, "group")
		end)
	end
	Net.Event("StartActivity").OnServerEvent:Connect(function(player, job, mode)
		if typeof(job) == "string" then
			Hub.StartJob(player, job, if mode == "group" then "group" else "solo")
		end
	end)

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
