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

type Row = { rank: number, name: string, score: number }
type BoardTab = { key: string, title: string, unit: string, rows: { Row } }
local boardTabs: { BoardTab } = {}
local tabIndex = 1

local function bestOf(prefix: string): number?
	local best: number? = nil
	for name, value in Players.LocalPlayer:GetAttributes() do
		if name:sub(1, #prefix) == prefix and type(value) == "number" then
			best = math.max(best or value, value)
		end
	end
	return best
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
	local function best(prefix: string): string
		local v = bestOf(prefix)
		return if v then tostring(v) else "–"
	end
	local stamps = `{stamp("Kitchen", "H308 The Pass")}   {stamp("FrontDesk", "H202+H307 Front Desk")}   {stamp(
		"Revenue",
		"H323 Revenue"
	)}`
	local bests = `YOUR BESTS · Kitchen {best("Best_Kitchen_")} · Desk {best("Best_FrontDesk_")} · RevPAR {best(
		"Best_Revenue_"
	)}`
	local lines = { slam, stamps, `<font color="#ffffff">{bests}</font>` }
	local tab = boardTabs[tabIndex]
	if tab then
		table.insert(lines, `<font color="#7dc242">TOP 10 · {string.upper(tab.title)}</font>`)
		if #tab.rows == 0 then
			table.insert(lines, `<font color="#cfd8e0">No scores yet. Be the first!</font>`)
		end
		local row = {}
		for i, r in tab.rows do
			table.insert(row, `<font color="#ffffff">{r.rank}. {r.name}  {r.score}</font>`)
			if i % 2 == 0 or i == #tab.rows then
				table.insert(lines, table.concat(row, "      "))
				table.clear(row)
			end
		end
	end
	label.Text = table.concat(lines, "\n")
end

function WorldFx.Start()
	RunService.RenderStepped:Connect(updateBars)

	local p = Players.LocalPlayer
	for _, job in { "Kitchen", "FrontDesk", "Revenue" } do
		p:GetAttributeChangedSignal("Stamp_" .. job):Connect(refreshBoard)
	end
	p:GetAttributeChangedSignal("SlamClaimed"):Connect(refreshBoard)
	p.AttributeChanged:Connect(function(name)
		if name:sub(1, 5) == "Best_" then
			refreshBoard()
		end
	end)
	-- Board tabs flip every 6 seconds.
	task.spawn(function()
		while true do
			task.wait(6)
			if #boardTabs > 0 then
				tabIndex = tabIndex % #boardTabs + 1
				refreshBoard()
			end
		end
	end)
	-- Kiosk stands read "Try on", "Equip" or "Unequip" for this player (local-only text change).
	local function refreshStands()
		local world = workspace:FindFirstChild("World")
		local kiosk = world and world:FindFirstChild("Hub") and world.Hub:FindFirstChild("HUB-SHOP-01")
		if not kiosk then
			return
		end
		for _, item in { { "COS-01", "Hat" }, { "COS-02", "Tag" } } do
			local anchor = kiosk:FindFirstChild(item[1] .. "Prompt")
			local prompt = anchor and anchor:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				local owned = p:GetAttribute("Owned_" .. item[1]) == true
				local on = p:GetAttribute("Equipped_" .. item[2]) == item[1]
				prompt.ActionText = if not owned then "Try on" elseif on then "Unequip" else "Equip"
				prompt.ObjectText = if item[1] == "COS-01" then "Chef's Hat · 300" else "Golden Name Tag · 600"
			end
		end
	end
	p.AttributeChanged:Connect(function(name)
		if name:sub(1, 6) == "Owned_" or name:sub(1, 9) == "Equipped_" then
			refreshStands()
		end
	end)
	task.delay(3, refreshStands)
	task.spawn(function()
		local world = workspace:WaitForChild("World", 30)
		local hub = world and world:WaitForChild("Hub", 30)
		if hub then
			hub:WaitForChild("HUB-BOARD-01", 30)
			refreshBoard()
		end
	end)
end

-- Only tabs with scores rotate (there are 21: desk and kitchen per team size, RevPAR per hotel). With none,
-- the first tab stays up with its "be the first" line.
function WorldFx.SetRecords(tabs: { BoardTab })
	local filled = {}
	for _, t in tabs do
		if #t.rows > 0 then
			table.insert(filled, t)
		end
	end
	boardTabs = if #filled > 0 then filled else { tabs[1] }
	tabIndex = math.clamp(tabIndex, 1, math.max(1, #tabs))
	refreshBoard()
end

function WorldFx.Say(speaker: Instance?, text: string)
	if speaker and speaker:IsA("BasePart") then
		pcall(function()
			TextChatService:DisplayBubble(speaker, text)
		end)
	end
end

return WorldFx
