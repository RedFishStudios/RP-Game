--!strict
-- Client-side presentation of server state in the world:
--  • guest patience bars (from the PatienceStart / PatienceTotal attributes; red under 30%, GDD FX-27)
--  • this player's stamps on the hub Grand Slam board
--  • NPC speech bubbles

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local WorldFx = {}

local GREEN = Color3.fromRGB(121, 185, 68)
local RED = Color3.fromRGB(208, 84, 63)

local function updateBars()
	local world = workspace:FindFirstChild("World")
	if not world then
		return
	end
	local serverNow = workspace:GetServerTimeNow()
	for _, room in world:GetChildren() do
		local guests = room:FindFirstChild("Guests")
		if guests then
			for _, guest in guests:GetChildren() do
				local total = guest:GetAttribute("PatienceTotal") :: number?
				local start = guest:GetAttribute("PatienceStart") :: number?
				local head = guest:FindFirstChild("Head")
				local info = head and head:FindFirstChild("GuestInfo")
				local bar = info and info:FindFirstChild("Patience")
				local fill = bar and bar:FindFirstChild("Fill") :: Frame?
				if fill and total and start then
					local frac = math.clamp(1 - (serverNow - start) / total, 0, 1)
					fill.Size = UDim2.fromScale(frac, 1)
					fill.BackgroundColor3 = if frac < 0.3 then RED else GREEN
				end
			end
		end
	end
end

local function boardLabel(): TextLabel?
	local world = workspace:FindFirstChild("World")
	local hub = world and world:FindFirstChild("Hub")
	local board = hub and hub:FindFirstChild("HUB-BOARD-01")
	local surface = board and board:FindFirstChildOfClass("SurfaceGui")
	return surface and surface:FindFirstChildOfClass("TextLabel")
end

local function refreshBoard()
	local label = boardLabel()
	if not label then
		return
	end
	local p = Players.LocalPlayer
	local function stamp(job: string, text: string): string
		local done = p:GetAttribute("Stamp_" .. job) == true
		return if done then `<font color="#7dc242">✔ {text}</font>` else `○ {text}`
	end
	local slam = if p:GetAttribute("SlamClaimed")
		then `<font color="#f2c14e">🏅 GRAND SLAM COMPLETE</font>`
		else "GRAND SLAM · clear all three jobs for +500 Gold"
	label.Text = `{slam}\n{stamp("Kitchen", "H308 The Pass")}   {stamp("FrontDesk", "H202+H307 Front Desk")}   {stamp(
		"Revenue",
		"H323 Revenue"
	)}`
end

function WorldFx.Start()
	RunService.RenderStepped:Connect(updateBars)

	local p = Players.LocalPlayer
	for _, job in { "Kitchen", "FrontDesk", "Revenue" } do
		p:GetAttributeChangedSignal("Stamp_" .. job):Connect(refreshBoard)
	end
	p:GetAttributeChangedSignal("SlamClaimed"):Connect(refreshBoard)
	task.spawn(function()
		local world = workspace:WaitForChild("World", 30)
		local hub = world and world:WaitForChild("Hub", 30)
		if hub then
			hub:WaitForChild("HUB-BOARD-01", 30)
			refreshBoard()
		end
	end)
end

function WorldFx.Say(speaker: Instance?, text: string)
	if speaker and speaker:IsA("BasePart") then
		pcall(function()
			TextChatService:DisplayBubble(speaker, text)
		end)
	end
end

return WorldFx
