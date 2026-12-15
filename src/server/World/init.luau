--!strict
-- Builds the whole map from code into Workspace.World (replacing any previous build), so the layout lives in
-- git. Run at server start; it can also be run in Edit mode through MCP to preview the map.

local Lighting = game:GetService("Lighting")
local PhysicsService = game:GetService("PhysicsService")

local FrontDeskRoom = require(script.FrontDeskRoom)
local KitchenRoom = require(script.KitchenRoom)
local RevenueRoom = require(script.RevenueRoom)
local Hub = require(script.Hub)

export type WorldRefs = {
	hub: Hub.HubRefs,
	frontDesks: { FrontDeskRoom.FrontDeskRefs },
	kitchens: { KitchenRoom.KitchenRefs },
	offices: { RevenueRoom.RevenueRefs },
}

local World = {}

World.FRONT_DESK_COPIES = 3
World.COPY_SPACING = 160

World.Groups = { Players = "Players", Npcs = "Npcs" }

local function setupCollisionGroups()
	for _, g in World.Groups do
		if not PhysicsService:IsCollisionGroupRegistered(g) then
			PhysicsService:RegisterCollisionGroup(g)
		end
	end
	-- GDD §2: keep collision off for character pairs.
	PhysicsService:CollisionGroupSetCollidable(World.Groups.Players, World.Groups.Players, false)
	PhysicsService:CollisionGroupSetCollidable(World.Groups.Players, World.Groups.Npcs, false)
	PhysicsService:CollisionGroupSetCollidable(World.Groups.Npcs, World.Groups.Npcs, false)
end

local function setupLighting()
	Lighting.ClockTime = 13.5
	Lighting.Brightness = 2.5
	Lighting.Ambient = Color3.fromRGB(150, 145, 135)
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 165, 155)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local a = Instance.new("Atmosphere")
		a.Density = 0.25
		a.Haze = 0.5
		a.Color = Color3.fromRGB(220, 235, 245)
		a.Parent = Lighting
	end
end

function World.SetCollisionGroup(model: Instance, group: string)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = group
		end
	end
end

function World.Build(): WorldRefs
	setupCollisionGroups()
	setupLighting()

	local old = workspace:FindFirstChild("World")
	if old then
		old:Destroy()
	end
	-- The starter template's baseplate and spawn would overlap the atrium floor.
	for _, name in { "Baseplate", "SpawnLocation" } do
		local inst = workspace:FindFirstChild(name)
		if inst then
			inst:Destroy()
		end
	end

	local root = Instance.new("Folder")
	root.Name = "World"
	root.Parent = workspace

	local hub = Hub.Build(root)
	local frontDesks = {}
	for i = 1, World.FRONT_DESK_COPIES do
		local origin = CFrame.new(200 + (i - 1) * World.COPY_SPACING, 0, 0)
		table.insert(frontDesks, FrontDeskRoom.Build(root, `FrontDesk{i}`, origin))
	end
	-- Kitchens sit in their own row north of the front desks (plan depth maps to −Z).
	local kitchens = {}
	for i = 1, World.FRONT_DESK_COPIES do
		local origin = CFrame.new(200 + (i - 1) * World.COPY_SPACING, 0, -160)
		table.insert(kitchens, KitchenRoom.Build(root, `Kitchen{i}`, origin))
	end
	local offices = {}
	for i = 1, World.FRONT_DESK_COPIES do
		local origin = CFrame.new(200 + (i - 1) * World.COPY_SPACING, 0, -320)
		table.insert(offices, RevenueRoom.Build(root, `Revenue{i}`, origin))
	end
	return { hub = hub, frontDesks = frontDesks, kitchens = kitchens, offices = offices }
end

return World
