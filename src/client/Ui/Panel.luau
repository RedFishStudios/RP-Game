--!strict
-- Choice panel opened by a desk station (key tags, printed bills, department buttons, spoken lines).
-- Shows the options only; grades stay on the server (GDD §5: never show the grade in advance).

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hud = require(script.Parent.Hud)
local Net = require(ReplicatedStorage.Shared.Net)
local Theme = require(script.Parent.Theme)

local Panel = {}

local current: Frame? = nil
local gui: ScreenGui

function Panel.Mount(screen: ScreenGui)
	gui = screen
end

function Panel.Close()
	if current then
		current:Destroy()
		current = nil
	end
	Hud.SetToastsVisible(true)
	if GuiService.SelectedObject then
		GuiService.SelectedObject = nil
	end
end

export type PanelData = {
	token: string,
	title: string,
	subtitle: string,
	who: string,
	prompt: string,
	options: { string },
}

function Panel.Open(data: PanelData)
	Panel.Close()
	-- Docked to the right on wide screens so the guest stays visible; centred on phones.
	local wide = gui.AbsoluteSize.X >= 900
	local root = Theme.make("Frame", {
		Name = "ChoicePanel",
		AnchorPoint = if wide then Vector2.new(1, 0.5) else Vector2.new(0.5, 1),
		Position = if wide then UDim2.new(1, -20, 0.5, 0) else UDim2.new(0.5, 0, 1, -10),
		Size = if wide then UDim2.fromOffset(440, 0) else UDim2.fromScale(0.96, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Paper,
		ZIndex = 40,
		Parent = gui,
	}, {
		Theme.make("UISizeConstraint", { MaxSize = Vector2.new(520, math.huge) }),
		Theme.corner(14),
		Theme.pad(16),
		Theme.list(8),
		Theme.make("UIStroke", { Color = Theme.Gold, Thickness = 3 }),
	})
	current = root
	Hud.SetToastsVisible(false)
	Theme.fit(root, 0.72)

	Theme.text(data.title, 24, { LayoutOrder = 1, Font = Theme.Heading, TextColor3 = Theme.Navy, Parent = root })
	Theme.text(data.who, 14, { LayoutOrder = 2, Font = Theme.Bold, TextColor3 = Theme.PaperDim, Parent = root })
	Theme.text(data.prompt, 17, { LayoutOrder = 3, Parent = root })
	Theme.text(data.subtitle, 14, { LayoutOrder = 4, TextColor3 = Theme.PaperDim, Parent = root })

	local first: TextButton? = nil
	for i, text in data.options do
		local b = Theme.button(text, Color3.fromRGB(251, 247, 234))
		b.LayoutOrder = 10 + i
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.Font = Theme.Bold
		b.TextSize = 16
		b.ZIndex = 41
		Theme.make("UIStroke", {
			Color = Color3.fromRGB(216, 206, 172),
			Thickness = 2,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = b,
		})
		b.Parent = root
		b.Activated:Connect(function()
			if current ~= root then
				return
			end
			Panel.Close()
			Net.Event("Choose"):FireServer(data.token, i)
		end)
		first = first or b
	end
	local back = Theme.button("Step away", Theme.Navy, Theme.White)
	back.LayoutOrder = 99
	back.TextSize = 15
	back.ZIndex = 41
	back.Parent = root
	back.Activated:Connect(Panel.Close)

	if
		GuiService:IsTenFootInterface()
		or GuiService.SelectedObject ~= nil
		or game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Gamepad
	then
		GuiService.SelectedObject = first
	end
end

return Panel
