--!strict
-- Cosmetics kiosk (docs/GDD.md §7): try on at a stand, hold Buy at the till, equip at the stand. Slots are
-- independent; duplicates become Equip. Equipped cosmetics are built on the character by the server so every
-- player sees them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(script.Parent.Economy)
local HubWorld = require(script.Parent.World.Hub)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopContent = require(ReplicatedStorage.Shared.Content.Shop)

local Shop = {}

local toast = Net.Event("Toast")
local card = Net.Event("ShopCard")

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function buildHat(head: BasePart): Model
	local m = Instance.new("Model")
	m.Name = "Cosmetic_Hat"
	local function part(name: string, size: Vector3, color: Color3, offset: CFrame)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Cylinder
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		-- Cylinders run along X: stand them upright.
		p.CFrame = head.CFrame * offset * CFrame.Angles(0, 0, math.rad(90))
		p.Parent = m
		weld(head, p)
	end
	part("Band", Vector3.new(0.35, 1.35, 1.35), Color3.fromRGB(125, 194, 66), CFrame.new(0, 0.7, 0))
	part("Crown", Vector3.new(1.1, 1.5, 1.5), Color3.new(1, 1, 1), CFrame.new(0, 1.4, 0))
	return m
end

local function buildTag(head: BasePart, name: string): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Cosmetic_Tag"
	gui.Size = UDim2.fromOffset(180, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	gui.MaxDistance = 60
	gui.AlwaysOnTop = false
	local plate = Instance.new("TextLabel")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = Color3.fromRGB(242, 193, 78)
	plate.TextColor3 = Color3.fromRGB(40, 32, 10)
	plate.Font = Enum.Font.GothamBold
	plate.TextScaled = true
	plate.Text = name -- the Roblox display name (already moderated), no player-typed text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = plate
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(150, 110, 20)
	stroke.Thickness = 2
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = plate
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = plate
	plate.Parent = gui
	gui.Adornee = head
	return gui
end

-- Rebuilds this player's visible cosmetics from their equipped slots.
function Shop.Apply(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head") :: BasePart?
	if not character or not head then
		return
	end
	for _, old in character:GetChildren() do
		if old.Name:sub(1, 9) == "Cosmetic_" then
			old:Destroy()
		end
	end
	if Economy.Equipped(player, "Hat") == "COS-01" then
		buildHat(head).Parent = character
	end
	if Economy.Equipped(player, "Tag") == "COS-02" then
		buildTag(head, player.DisplayName).Parent = character
	end
end

local function sendCard(player: Player, item: ShopContent.Item)
	local gold = Economy.Gold(player)
	local can, why = Economy.CanSpend(player)
	card:FireClient(player, {
		id = item.id,
		name = item.name,
		blurb = item.blurb,
		price = item.price,
		balance = gold,
		after = gold - item.price,
		owned = player:GetAttribute("Owned_" .. item.id) == true,
		blocked = if can then nil else why,
	})
end

function Shop.Init(refs: HubWorld.HubRefs)
	for id, prompt in refs.shop.stands do
		local item = ShopContent.Find(id) :: ShopContent.Item
		prompt.Triggered:Connect(function(player)
			if player:GetAttribute("Owned_" .. id) then
				local on = Economy.Equipped(player, item.slot) == id
				Economy.Equip(player, item.slot, if on then nil else id)
				Shop.Apply(player)
				toast:FireClient(player, if on then `{item.name} unequipped.` else `{item.name} equipped!`, "good")
				return
			end
			player:SetAttribute("Previewing", id)
			sendCard(player, item)
		end)
	end
	refs.shop.till.Triggered:Connect(function(player)
		local id = player:GetAttribute("Previewing")
		local item = if typeof(id) == "string" then ShopContent.Find(id) else nil
		if not item then
			toast:FireClient(player, "Try something on at a stand first, then hold Buy here.", "")
			return
		end
		local ok, message = Economy.Buy(player, item.id, item.price)
		toast:FireClient(
			player,
			if ok then `🛍️ {item.name} purchased! Equip it at its stand.` else message,
			if ok then "good" else "bad"
		)
		if ok then
			player:SetAttribute("Previewing", nil)
		end
		sendCard(player, item)
	end)

	local function onCharacter(player: Player)
		task.defer(Shop.Apply, player)
	end
	for _, p in Players:GetPlayers() do
		p.CharacterAdded:Connect(function()
			onCharacter(p)
		end)
	end
	Players.PlayerAdded:Connect(function(p)
		p.CharacterAdded:Connect(function()
			onCharacter(p)
		end)
	end)
	Economy.Changed:Connect(function(player)
		Shop.Apply(player)
	end)
end

return Shop
