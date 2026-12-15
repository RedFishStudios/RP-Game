--!strict
-- HUD: Gold pill and current room (GDD §2: show Gold, current room and a return prompt only), plus toasts.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)

local Hud = {}

local toastBox: Frame

local function formatGold(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- onMenu opens the main menu; its button shows only on campus.
function Hud.Mount(gui: ScreenGui, onMenu: () -> ())
	local player = Players.LocalPlayer
	local top = Theme.make("Frame", {
		Name = "Top",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Parent = gui,
	}, { Theme.list(4) })
	local pill = Theme.make("TextLabel", {
		Name = "Gold",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Navy,
		BackgroundTransparency = 0.1,
		Font = Theme.Bold,
		TextSize = 20,
		TextColor3 = Theme.GoldHi,
		Text = "💰 0 Gold",
		Parent = top,
	}, { Theme.corner(20), Theme.make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }) })
	local room = Theme.make("TextLabel", {
		Name = "Room",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = Theme.Bold,
		TextSize = 15,
		TextColor3 = Theme.White,
		TextStrokeTransparency = 0.4,
		Text = "Campus",
		Parent = top,
	})

	local jobStatus = Theme.make("TextLabel", {
		Name = "JobStatus",
		LayoutOrder = 4,
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Navy,
		BackgroundTransparency = 0.25,
		Font = Theme.Bold,
		TextSize = 16,
		TextColor3 = Theme.White,
		Text = "",
		Visible = false,
		Parent = top,
	}, { Theme.corner(14), Theme.make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })
	local jobLine = Theme.make("TextLabel", {
		Name = "JobLine",
		LayoutOrder = 5,
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = Theme.Bold,
		TextSize = 16,
		TextColor3 = Theme.GoldHi,
		TextStrokeTransparency = 0.3,
		Text = "",
		Visible = false,
		Parent = top,
	})

	local menuButton = Theme.button("📋 Activities", Theme.Green)
	menuButton.Name = "MenuButton"
	menuButton.AutomaticSize = Enum.AutomaticSize.X
	menuButton.Size = UDim2.fromOffset(0, Theme.MinTarget)
	menuButton.Position = UDim2.fromOffset(12, 8)
	menuButton.Parent = gui
	menuButton.Activated:Connect(onMenu)

	local save = Theme.make("TextLabel", {
		Name = "SaveStatus",
		LayoutOrder = 3,
		Size = UDim2.fromOffset(0, 20),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Font = Theme.Bold,
		TextSize = 14,
		TextColor3 = Color3.fromRGB(255, 220, 150),
		TextStrokeTransparency = 0.4,
		Text = "",
		Visible = false,
		Parent = top,
	})
	local SAVE_TEXT = {
		loading = "Loading your progress…",
		saving = "💾 Saving…",
		pending = "⚠ Save pending — retrying",
		unavailable = "⚠ Progress can't be saved right now",
	}

	local lastGold = 0
	local function refresh()
		local gold = (player:GetAttribute("Gold") :: number?) or 0
		pill.Text = `💰 {formatGold(gold)} Gold`
		if gold > lastGold then
			pill.TextSize = 26
			TweenService:Create(pill, TweenInfo.new(0.35, Enum.EasingStyle.Back), { TextSize = 20 }):Play()
		end
		lastGold = gold
		room.Text = (player:GetAttribute("Room") :: string?) or "Campus"
		menuButton.Visible = player:GetAttribute("Room") == "Campus"
		local status = SAVE_TEXT[player:GetAttribute("SaveStatus") :: any]
		save.Text = status or ""
		save.Visible = status ~= nil
		local js = player:GetAttribute("JobStatus") :: string?
		jobStatus.Text = js or ""
		jobStatus.Visible = js ~= nil
		local jl = player:GetAttribute("JobLine") :: string?
		jobLine.Text = jl or ""
		jobLine.Visible = jl ~= nil
	end
	player:GetAttributeChangedSignal("Gold"):Connect(refresh)
	player:GetAttributeChangedSignal("Room"):Connect(refresh)
	player:GetAttributeChangedSignal("SaveStatus"):Connect(refresh)
	player:GetAttributeChangedSignal("JobStatus"):Connect(refresh)
	player:GetAttributeChangedSignal("JobLine"):Connect(refresh)
	refresh()

	-- Toasts sit under the Gold pill: the bottom of the screen belongs to touch controls and the choice panel.
	toastBox = Theme.make("Frame", {
		Name = "Toasts",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 76),
		Size = UDim2.fromScale(0.6, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 80,
		Parent = gui,
	}, {
		Theme.make("UISizeConstraint", { MaxSize = Vector2.new(560, math.huge) }),
		Theme.make("UIListLayout", {
			Padding = UDim.new(0, 6),
			VerticalAlignment = Enum.VerticalAlignment.Top,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	-- Keep toasts just below the top stack, which grows while a job shows its status lines.
	local function place()
		toastBox.Position = UDim2.new(0.5, 0, 0, math.max(76, top.AbsoluteSize.Y + 16))
	end
	top:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	place()
end

-- The choice panel hides toasts while it is open so they never cover the guest's request or the answers.
function Hud.SetToastsVisible(visible: boolean)
	if toastBox then
		toastBox.Visible = visible
	end
end

local order = 0
function Hud.Toast(text: string, kind: string?)
	if not toastBox then
		return
	end
	order += 1
	local bg = if kind == "good"
		then Color3.fromRGB(229, 244, 212)
		elseif kind == "bad" then Color3.fromRGB(255, 227, 223)
		else Theme.Paper
	local fg = if kind == "good"
		then Color3.fromRGB(43, 77, 18)
		elseif kind == "bad" then Color3.fromRGB(122, 31, 22)
		else Theme.Ink
	local t = Theme.make("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = bg,
		Font = Theme.Bold,
		TextSize = 17,
		TextColor3 = fg,
		TextWrapped = true,
		Text = text,
		ZIndex = 81,
		Parent = toastBox,
	}, { Theme.corner(10) :: Instance, Theme.pad(10) })
	local life = if kind == "bad" then 3.2 else 2.6
	task.delay(life, function()
		local tw = TweenService:Create(t, TweenInfo.new(0.3), { BackgroundTransparency = 1, TextTransparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		t:Destroy()
	end)
	-- Keep at most four on screen.
	local kids = {}
	for _, c in toastBox:GetChildren() do
		if c:IsA("TextLabel") then
			table.insert(kids, c)
		end
	end
	if #kids > 4 then
		table.sort(kids, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		kids[1]:Destroy()
	end
end

return Hud
