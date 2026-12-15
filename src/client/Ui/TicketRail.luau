--!strict
-- On-screen copy of the ticket rail at The Pass (GDD §4: "Use the rail for ingredients, caller, patience and
-- plated checks"). Reads the attributes the server mirrors onto the paper tickets (Items, Plated, Left, Vip), so
-- it needs no remote of its own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Content = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Content"):WaitForChild("Kitchen"))
local Theme = require(script.Parent.Theme)

local TicketRail = {}

local ROOM = "The Pass · H308"

local root: Frame
local cards: { [number]: TextLabel } = {}

local function icon(id: string): string
	for _, f in Content.Foods do
		if f.id == id then
			return f.icon
		end
	end
	return "?"
end

local function findPass(): Instance?
	local world = workspace:FindFirstChild("World")
	local character = Players.LocalPlayer.Character
	if not world or not character then
		return nil
	end
	local here = character:GetPivot().Position
	for _, m in world:GetChildren() do
		if m.Name:match("^Kitchen%d") and m:IsA("Model") then
			local pass = m:FindFirstChild("KIT-PASS-01")
			if pass and pass:IsA("Model") and (pass:GetPivot().Position - here).Magnitude < 60 then
				return pass
			end
		end
	end
	return nil
end

function TicketRail.Mount(gui: ScreenGui)
	root = Theme.make("Frame", {
		Name = "TicketRail",
		-- Top-left: the bottom corners belong to the touch thumbstick and jump button (GDD §2).
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	}, { Theme.list(4) })
	Theme.fit(root, 0.62)
	local list = root:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	list.HorizontalAlignment = Enum.HorizontalAlignment.Left
	for i = 1, 7 do
		cards[i] = Theme.make("TextLabel", {
			Name = "Ticket" .. i,
			LayoutOrder = i,
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Theme.Paper,
			Font = Theme.Bold,
			TextSize = 15,
			TextColor3 = Theme.Navy,
			RichText = true,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Left,
			Visible = false,
			Parent = root,
		}, {
			Theme.corner(8),
			Theme.make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
		})
	end

	task.spawn(function()
		while true do
			task.wait(0.25)
			local inKitchen = Players.LocalPlayer:GetAttribute("Room") == ROOM
			local pass = if inKitchen then findPass() else nil
			root.Visible = pass ~= nil
			if pass then
				for i = 1, 7 do
					local paper = pass:FindFirstChild("Ticket" .. i)
					local items = paper and paper:GetAttribute("Items") :: string?
					local card = cards[i]
					card.Visible = items ~= nil
					if paper and items then
						local plated = {}
						for id in string.gmatch((paper:GetAttribute("Plated") :: string?) or "", "[^,]+") do
							plated[id] = true
						end
						local parts = {}
						for id in string.gmatch(items, "[^,]+") do
							table.insert(parts, (if plated[id] then "✅" else "") .. icon(id))
						end
						local left = math.ceil((paper:GetAttribute("Left") :: number?) or 0)
						local vip = paper:GetAttribute("Vip") == true
						card.BackgroundColor3 = if vip then Theme.Gold else Theme.Paper
						card.TextColor3 = if left <= 8 then Theme.Red else Theme.Navy
						card.Text = `{if vip then "⭐" else ""}<b>{i}</b>  {table.concat(parts, " ")}  ⏳{left}s`
					end
				end
			end
		end
	end)
end

return TicketRail
