--!strict
-- Shared colours, fonts and a tiny element factory for the client UI (GDD §2: green for actions, gold for
-- rewards, navy text, cream paper; 48 px minimum touch targets).

local Theme = {}

Theme.Paper = Color3.fromRGB(246, 240, 221)
Theme.PaperDim = Color3.fromRGB(122, 133, 119)
Theme.Ink = Color3.fromRGB(38, 51, 42)
Theme.Navy = Color3.fromRGB(22, 48, 74)
Theme.Green = Color3.fromRGB(125, 194, 66)
Theme.DarkGreen = Color3.fromRGB(43, 122, 31)
Theme.Gold = Color3.fromRGB(242, 193, 78)
Theme.GoldHi = Color3.fromRGB(255, 217, 122)
Theme.Red = Color3.fromRGB(168, 50, 42)
Theme.Panel = Color3.fromRGB(19, 42, 30)
Theme.White = Color3.new(1, 1, 1)

Theme.Heading = Enum.Font.FredokaOne
Theme.Body = Enum.Font.GothamMedium
Theme.Bold = Enum.Font.GothamBold
Theme.Mono = Enum.Font.Code

Theme.MinTarget = 48

Theme.GradeColors = {
	S = Color3.fromRGB(43, 122, 31),
	A = Color3.fromRGB(78, 143, 34),
	B = Color3.fromRGB(160, 129, 24),
	C = Color3.fromRGB(179, 84, 30),
	D = Color3.fromRGB(168, 50, 42),
}

-- make("Frame", { Size = ..., Parent = ... }, { children })
function Theme.make(className: string, props: any, children: any): any
	local inst = Instance.new(className)
	for k, v in (props or {}) :: { [string]: any } do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	for _, c in (children or {}) :: { Instance } do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function Theme.corner(radius: number): Instance
	return Theme.make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Theme.pad(px: number): Instance
	local u = UDim.new(0, px)
	return Theme.make("UIPadding", { PaddingLeft = u, PaddingRight = u, PaddingTop = u, PaddingBottom = u })
end

function Theme.list(gap: number, horizontal: boolean?): UIListLayout
	return Theme.make("UIListLayout", {
		Padding = UDim.new(0, gap),
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
end

-- Auto-height text label.
function Theme.text(text: string, size: number, opts: { [string]: any }?): TextLabel
	local props: { [string]: any } = {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Font = Theme.Body,
		TextSize = size,
		TextColor3 = Theme.Ink,
		TextWrapped = true,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = text,
	}
	for k, v in (opts or {}) :: { [string]: any } do
		props[k] = v
	end
	return Theme.make("TextLabel", props)
end

function Theme.button(text: string, color: Color3, textColor: Color3?): TextButton
	return Theme.make("TextButton", {
		Size = UDim2.new(1, 0, 0, Theme.MinTarget),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = color,
		AutoButtonColor = true,
		Font = Theme.Bold,
		TextSize = 18,
		TextColor3 = textColor or Theme.Ink,
		TextWrapped = true,
		Text = text,
	}, { Theme.corner(10) :: Instance, Theme.pad(10) })
end

-- Shrinks `frame` with a UIScale so its natural height fits in `share` of the screen (small phones).
function Theme.fit(frame: GuiObject, share: number?)
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local function update()
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local natural = frame.AbsoluteSize.Y / math.max(scale.Scale, 0.01)
		local width = frame.AbsoluteSize.X / math.max(scale.Scale, 0.01)
		local available = camera.ViewportSize.Y * (share or 0.9)
		local s = math.min(1, available / math.max(natural, 1), camera.ViewportSize.X * 0.96 / math.max(width, 1))
		s = math.clamp(s, 0.55, 1)
		if math.abs(s - scale.Scale) > 0.01 then
			scale.Scale = s
		end
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	task.defer(update)
end

-- A centred modal card on a dimmed backdrop. Returns (root, card). Destroy root to close.
function Theme.modal(parent: Instance, maxWidth: number): (Frame, Frame)
	local root = Theme.make("Frame", {
		Name = "Modal",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(4, 10, 7),
		BackgroundTransparency = 0.35,
		ZIndex = 50,
		Parent = parent,
	})
	local scroller = Theme.make("ScrollingFrame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.94, 0.9),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 51,
		Parent = root,
	}, {
		Theme.make("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})
	local card = Theme.make("Frame", {
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Paper,
		ZIndex = 52,
		Parent = scroller,
	}, {
		Theme.make("UISizeConstraint", { MaxSize = Vector2.new(maxWidth, math.huge) }),
		Theme.corner(16),
		Theme.pad(20),
		Theme.list(12),
	})
	Theme.fit(card)
	return root, card
end

return Theme
