--!strict
-- Job lobby card: who's in, the 10-second ready check, Start now for the host, and queue position with Cancel
-- when every room copy is busy (docs/GDD.md §2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.Net)
local Theme = require(script.Parent.Theme)

local LobbyCard = {}

local gui: ScreenGui
local root: Frame? = nil
local ticker: RBXScriptConnection? = nil

function LobbyCard.Mount(screen: ScreenGui)
	gui = screen
end

local function close()
	if ticker then
		ticker:Disconnect()
		ticker = nil
	end
	if root then
		root:Destroy()
		root = nil
	end
end

export type State = {
	job: string,
	title: string,
	members: { string },
	max: number,
	isHost: boolean,
	deadline: number,
	serverNow: number,
	queued: boolean,
	position: number?,
}

function LobbyCard.Show(state: State?)
	close()
	if not state then
		return
	end
	local frame = Theme.make("Frame", {
		Name = "LobbyCard",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 70),
		Size = UDim2.fromOffset(300, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Paper,
		ZIndex = 30,
		Parent = gui,
	}, {
		Theme.corner(14),
		Theme.pad(12),
		Theme.list(6),
		Theme.make("UIStroke", { Color = Theme.Green, Thickness = 3 }),
	})
	root = frame
	Theme.fit(frame, 0.6)
	Theme.text(
		`<b>{state.title}</b> lobby`,
		20,
		{ LayoutOrder = 1, Font = Theme.Heading, TextColor3 = Theme.Navy, ZIndex = 31, Parent = frame }
	)
	Theme.text(`👥 {#state.members}/{state.max}: {table.concat(state.members, ", ")}`, 14, {
		LayoutOrder = 2,
		ZIndex = 31,
		Parent = frame,
	})
	local status = Theme.text("", 15, { LayoutOrder = 3, Font = Theme.Bold, ZIndex = 31, Parent = frame })
	if state.queued then
		status.Text =
			`⏳ All rooms are busy. You're #{state.position or 1} in the queue — we'll start as soon as one frees up.`
	else
		-- Count down against the server clock.
		local offset = state.serverNow - workspace:GetServerTimeNow()
		ticker = RunService.Heartbeat:Connect(function()
			local left = math.max(0, math.ceil(state.deadline - (workspace:GetServerTimeNow() + offset)))
			status.Text = if #state.members < state.max
				then `Starting in {left}s · friends can join at the arch`
				else `Starting in {left}s`
		end)
	end
	if state.isHost and not state.queued then
		local start = Theme.button("▶ Start now", Theme.Green)
		start.LayoutOrder = 4
		start.ZIndex = 31
		start.Parent = frame
		start.Activated:Connect(function()
			Net.Event("LobbyAction"):FireServer("start")
		end)
	end
	local leave = Theme.button(if state.queued then "Cancel" else "Leave lobby", Theme.Navy, Theme.White)
	leave.LayoutOrder = 5
	leave.ZIndex = 31
	leave.TextSize = 15
	leave.Parent = frame
	leave.Activated:Connect(function()
		Net.Event("LobbyAction"):FireServer("leave")
	end)
end

return LobbyCard
