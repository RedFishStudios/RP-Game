--!strict
-- RemoteEvents shared by server and client. The server creates them under ReplicatedStorage.Remotes;
-- clients wait for them. Clients only ever send intents; the server validates and owns all results.
--
-- Server -> client
--   Toast(text: string, kind: "good"|"bad"|"")
--   OpenPanel(panel: { token, title, subtitle, prompt, options: {string} })   choices at a desk station
--   ClosePanel()
--   DaySheet(sheet)          end-of-day score sheet
--   FinalReport(report)      end-of-shift report and Gold
--   Say(speaker: Instance, text: string)   speech bubble over an NPC
--   ShopCard(card)           kiosk try-on card: price, balance, result or shortfall
--   Lobby(state?)            job lobby state for this player (nil closes it)
--   Records(boards)          leaderboard tabs for the hub board
-- Client -> server
--   Choose(token: string, index: number)   answer an open panel
--   Ack(kind: "DaySheet")                  acknowledge the day sheet
--   ReturnToCampus()                       leave the job after the final report
--   StartActivity(job: string, mode: "solo"|"group")   main menu pick (Hub.Arches[].job)
--   LobbyAction(action: "start"|"leave")  host starts now / member leaves or cancels the queue

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"Toast",
	"OpenPanel",
	"ClosePanel",
	"DaySheet",
	"FinalReport",
	"Say",
	"Choose",
	"Ack",
	"ReturnToCampus",
	"StartActivity",
	"ShopCard",
	"Lobby",
	"LobbyAction",
	"Records",
	"RevenueState", -- server → client: the week, tonight's numbers and the ledger (nil closes the terminal)
	"RevenueAction", -- client → server: ("open", night, price) commits a night once
}

local Net = {}

local folder: Folder
if RunService:IsServer() then
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		folder = existing :: Folder
	else
		local created = Instance.new("Folder")
		created.Name = "Remotes"
		for _, name in NAMES do
			local ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = created
		end
		created.Parent = ReplicatedStorage
		folder = created
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

function Net.Event(name: string): RemoteEvent
	assert(table.find(NAMES, name), `Unknown remote {name}`)
	return folder:WaitForChild(name) :: RemoteEvent
end

return Net
