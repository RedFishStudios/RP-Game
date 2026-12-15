--!strict
-- Kiosk try-on card (docs/GDD.md §7): price, current balance and the balance after buying, or the exact
-- shortfall. While it is open the item is previewed on your own avatar (only you see the preview).

local Players = game:GetService("Players")

local Theme = require(script.Parent.Theme)

local ShopCard = {}

local gui: ScreenGui
local root: Frame? = nil
local preview: Instance? = nil
local token = 0

function ShopCard.Mount(screen: ScreenGui)
	gui = screen
end

local function clearPreview()
	if preview then
		preview:Destroy()
		preview = nil
	end
end

function ShopCard.Close()
	clearPreview()
	if root then
		root:Destroy()
		root = nil
	end
end

local function showPreview(id: string)
	clearPreview()
	local character = Players.LocalPlayer.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	if id == "COS-01" then
		local p = Instance.new("Part")
		p.Name = "PreviewHat"
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(1.4, 1.5, 1.5)
		p.Color = Color3.new(1, 1, 1)
		p.Transparency = 0.25
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.CFrame = head.CFrame * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(90))
		local w = Instance.new("WeldConstraint")
		w.Part0 = head
		w.Part1 = p
		w.Parent = p
		p.Parent = workspace
		preview = p
	elseif id == "COS-02" then
		local b = Instance.new("BillboardGui")
		b.Name = "PreviewTag"
		b.Size = UDim2.fromOffset(180, 34)
		b.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
		b.Adornee = head
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundColor3 = Color3.fromRGB(242, 193, 78)
		t.BackgroundTransparency = 0.2
		t.TextScaled = true
		t.Font = Enum.Font.GothamBold
		t.Text = Players.LocalPlayer.DisplayName
		t.Parent = b
		b.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		preview = b
	end
end

export type Card = {
	id: string,
	name: string,
	blurb: string,
	price: number,
	balance: number,
	after: number,
	owned: boolean,
	blocked: string?,
}

function ShopCard.Show(c: Card)
	ShopCard.Close()
	token += 1
	local mine = token
	local frame = Theme.make("Frame", {
		Name = "ShopCard",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(320, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Paper,
		ZIndex = 35,
		Parent = gui,
	}, {
		Theme.corner(14),
		Theme.pad(14),
		Theme.list(6),
		Theme.make("UIStroke", { Color = Theme.Gold, Thickness = 3 }),
	})
	root = frame
	Theme.fit(frame, 0.7)
	Theme.text(
		`<b>{c.name}</b>`,
		20,
		{ LayoutOrder = 1, Font = Theme.Heading, TextColor3 = Theme.Navy, ZIndex = 36, Parent = frame }
	)
	Theme.text(c.blurb, 14, { LayoutOrder = 2, ZIndex = 36, Parent = frame })
	local lines
	if c.owned then
		lines = "✔ You own this. Use its stand to equip or unequip it."
	elseif c.after >= 0 then
		lines =
			`Price <b>{c.price}</b> Gold\nBalance {c.balance} → <b>{c.after}</b> after buying\n\nHold <b>BUY</b> at the till to purchase.`
	else
		lines =
			`Price <b>{c.price}</b> Gold\nBalance {c.balance}\n<font color="#a8322a"><b>You need {-c.after} more Gold.</b></font>`
	end
	if c.blocked and not c.owned then
		lines ..= `\n<font color="#a8322a">{c.blocked}</font>`
	end
	Theme.text(lines, 15, { LayoutOrder = 3, ZIndex = 36, Parent = frame })
	Theme.text(
		"No cash value · cosmetic only",
		12,
		{ LayoutOrder = 4, TextColor3 = Theme.PaperDim, ZIndex = 36, Parent = frame }
	)
	local done = Theme.button("Close", Theme.Navy, Theme.White)
	done.LayoutOrder = 5
	done.ZIndex = 36
	done.TextSize = 15
	done.Parent = frame
	done.Activated:Connect(ShopCard.Close)
	if not c.owned then
		showPreview(c.id)
	end
	-- Walking away from the kiosk closes the card.
	task.spawn(function()
		while root == frame and mine == token do
			task.wait(0.5)
			local character = Players.LocalPlayer.Character
			local pos = character and character:GetPivot().Position
			if not pos or (pos - Vector3.new(10, 3, -24)).Magnitude > 16 then
				ShopCard.Close()
			end
		end
	end)
end

return ShopCard
