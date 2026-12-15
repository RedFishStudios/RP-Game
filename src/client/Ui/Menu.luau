--!strict
-- Main menu: shown on join and reopenable from the HUD while on campus. Players pick an activity (the
-- server validates and teleports them into a room copy) or close it to explore the atrium on foot.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local HubContent = require(ReplicatedStorage.Shared.Content.Hub)
local Net = require(ReplicatedStorage.Shared.Net)
local Theme = require(script.Parent.Theme)

local Menu = {}

local gui: ScreenGui
local root: Frame? = nil
local openChanged = Instance.new("BindableEvent")
Menu.Changed = openChanged.Event

function Menu.Mount(screen: ScreenGui)
	gui = screen
end

function Menu.IsOpen(): boolean
	return root ~= nil
end

function Menu.Close()
	if root then
		root:Destroy()
		root = nil
		GuiService.SelectedObject = nil
		openChanged:Fire(false)
	end
end

local function card(parent: Instance, order: number, arch: HubContent.Arch): TextButton?
	local open = arch.open
	local button = Theme.make("Frame", {
		Name = arch.job,
		LayoutOrder = order,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = if open then Theme.Paper else Color3.fromRGB(214, 208, 190),
		ZIndex = 62,
		Parent = parent,
	}, {
		Theme.corner(14),
		Theme.pad(14),
		Theme.make("UIStroke", {
			Color = if open then Theme.Gold else Color3.fromRGB(170, 164, 146),
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Theme.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 14),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	Theme.make("TextLabel", {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = if open then Theme.Navy else Color3.fromRGB(120, 120, 120),
		Text = arch.icon,
		TextSize = 34,
		Font = Theme.Body,
		ZIndex = 63,
		Parent = button,
	}, { Theme.corner(12) })
	local body = Theme.make("Frame", {
		LayoutOrder = 2,
		Size = UDim2.new(1, -78, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 63,
		Parent = button,
	}, { Theme.list(2) })
	local status = if open then `<font color="#2b7a1f">OPEN</font>` else `<font color="#8a8270">COMING SOON</font>`
	Theme.text(
		`<b>{arch.title}</b>  ·  {status}`,
		20,
		{ LayoutOrder = 1, Font = Theme.Heading, TextColor3 = Theme.Navy, ZIndex = 64, Parent = body }
	)
	Theme.text(`{arch.code}  ·  {arch.players}  ·  {arch.minutes}`, 13, {
		LayoutOrder = 2,
		Font = Theme.Bold,
		TextColor3 = Theme.PaperDim,
		ZIndex = 64,
		Parent = body,
	})
	Theme.text(arch.blurb, 15, { LayoutOrder = 3, ZIndex = 64, Parent = body })
	if not open then
		return nil
	end
	local row = Theme.make("Frame", {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, Theme.MinTarget),
		BackgroundTransparency = 1,
		ZIndex = 64,
		Parent = body,
	}, { Theme.list(8, true) })
	local solo = Theme.button("▶ Play solo", Theme.Green)
	solo.Size = UDim2.new(0.5, -4, 0, Theme.MinTarget)
	solo.ZIndex = 65
	solo.Parent = row
	solo.Activated:Connect(function()
		Menu.Close()
		Net.Event("StartActivity"):FireServer(arch.job, "solo")
	end)
	local group = Theme.button("👥 Play with others", Theme.Navy, Theme.White)
	group.Size = UDim2.new(0.5, -4, 0, Theme.MinTarget)
	group.ZIndex = 65
	group.Parent = row
	group.Activated:Connect(function()
		Menu.Close()
		Net.Event("StartActivity"):FireServer(arch.job, "group")
	end)
	return solo
end

function Menu.Open()
	if root or Players.LocalPlayer:GetAttribute("Room") ~= "Campus" then
		return
	end
	local backdrop = Theme.make("Frame", {
		Name = "MainMenu",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(12, 30, 20),
		BackgroundTransparency = 0.15,
		ZIndex = 60,
		Parent = gui,
	})
	root = backdrop
	local scroller = Theme.make("ScrollingFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.94),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 61,
		Parent = backdrop,
	}, {
		Theme.make("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
	local column = Theme.make("Frame", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 61,
		Parent = scroller,
	}, {
		Theme.make("UISizeConstraint", { MaxSize = Vector2.new(620, math.huge) }),
		Theme.list(12),
	})
	Theme.fit(column, 0.94)

	Theme.text(
		"🏨",
		52,
		{ LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 62, Parent = column }
	)
	Theme.text(HubContent.MenuTitle, 34, {
		LayoutOrder = 2,
		Font = Theme.Heading,
		TextColor3 = Theme.White,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 62,
		Parent = column,
	})
	Theme.text(HubContent.MenuSubtitle, 17, {
		LayoutOrder = 3,
		TextColor3 = Color3.fromRGB(214, 232, 200),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 62,
		Parent = column,
	})

	local first: TextButton? = nil
	for i, arch in HubContent.Arches do
		local b = card(column, 10 + i, arch)
		if b and not first then
			first = b
		end
	end

	local explore = Theme.button("🚶 Explore the campus first", Theme.Navy, Theme.White)
	explore.LayoutOrder = 30
	explore.ZIndex = 62
	explore.Parent = column
	explore.Activated:Connect(Menu.Close)

	Theme.text(HubContent.PrototypeNotice, 12, {
		LayoutOrder = 40,
		TextColor3 = Color3.fromRGB(170, 190, 160),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 62,
		Parent = column,
	})

	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = first
	end
	openChanged:Fire(true)
end

return Menu
