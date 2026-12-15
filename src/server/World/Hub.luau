--!strict
-- Hub atrium (docs/GDD.md §3, plates 01 and 05). Interior 80 × 64 studs.
-- Text faces: a part's Front face looks "north" (into the drawing); Back looks south towards the entrance.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(script.Parent.Build)
local HubContent = require(ReplicatedStorage.Shared.Content.Hub)

local C = Build.Colors

export type ArchRef = {
	arch: HubContent.Arch,
	prompt: ProximityPrompt,
	x: number,
}

export type HubRefs = {
	room: Build.Room,
	spawn: SpawnLocation,
	arrival: CFrame, -- where returning players are placed
	arches: { ArchRef },
	keeperSpot: CFrame,
	tutorSpot: CFrame,
	keeperPrompt: ProximityPrompt,
	tutorPrompt: ProximityPrompt,
	board: Part,
	shop: { stands: { [string]: ProximityPrompt }, till: ProximityPrompt }, -- stands keyed by item id
}

local Hub = {}

local W, D = 80, 64
local ARCH_X = { 14, 40, 66 }

local function trail(room: Build.Room, points: { Vector2 })
	local m = Instance.new("Model")
	m.Name = "FirstTimeTrail"
	m.Parent = room.model
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local dx, dz = b.X - a.X, b.Y - a.Y
		local len = math.sqrt(dx * dx + dz * dz)
		Build.Decal(room, "Trail", (a.X + b.X) / 2, (a.Y + b.Y) / 2, len + 0.8, 0.8, C.Green, {
			parent = m,
			yaw = math.deg(math.atan2(dz, dx)),
			material = Enum.Material.Neon,
		})
	end
end

local function arch(room: Build.Room, a: HubContent.Arch, x: number): ArchRef
	local m = Instance.new("Model")
	m.Name = a.id
	m.Parent = room.model
	-- Vestibule behind the opening, closed by a door panel.
	local po: Build.PartOpts = { parent = m, color = C.Wall }
	Build.Box(room, "VestibuleBack", x, D + 4.5, 14, 1, 14, po)
	Build.Box(room, "VestibuleL", x - 6.5, D + 2.5, 1, 3, 14, po)
	Build.Box(room, "VestibuleR", x + 6.5, D + 2.5, 1, 3, 14, po)
	Build.Box(room, "VestibuleRoof", x, D + 2.5, 14, 5, 1, { parent = m, color = C.Wall, y = 13 })
	Build.Box(room, "VestibuleFloor", x, D + 2.5, 12, 5, 1, { parent = m, color = C.Floor, y = -1 })
	local door = Build.Box(room, "Door", x, D + 3.8, 10, 0.4, 11.5, {
		parent = m,
		color = if a.open then C.Green else C.Steel,
	})
	Build.Text(door, if a.open then `{a.icon}\n{a.title}` else "COMING SOON", {
		face = Enum.NormalId.Back,
		color = C.White,
		font = Enum.Font.FredokaOne,
		padding = 40,
	})
	-- Gold arch trim around the opening.
	local trim: Build.PartOpts = { parent = m, color = C.Gold, collide = false }
	Build.Box(room, "TrimL", x - 6.2, D - 0.2, 0.6, 0.6, 12, trim)
	Build.Box(room, "TrimR", x + 6.2, D - 0.2, 0.6, 0.6, 12, trim)
	Build.Box(room, "TrimTop", x, D - 0.2, 13, 0.6, 0.6, { parent = m, color = C.Gold, collide = false, y = 12 })
	-- Sign above the arch: icon, module code, title.
	local sign = Build.Box(room, "Sign", x, D - 0.15, 14, 0.3, 3.4, { parent = m, color = C.Navy, y = 12.4 })
	Build.Text(sign, `{a.icon} <b>{a.code}</b>  ·  {a.title}`, {
		face = Enum.NormalId.Back,
		color = C.White,
		font = Enum.Font.FredokaOne,
	})
	local anchor = Build.Anchor(room, "PromptAnchor", x, 3, D - 1.5, m)
	local prompt = Build.Prompt(anchor, {
		action = if a.open then "Start / join shift" else "Coming soon",
		object = `{a.code} · {a.title}`,
		distance = 8,
		enabled = a.open,
	})
	return { arch = a, prompt = prompt, x = x }
end

local function npcSpot(room: Build.Room, x: number, z: number, faceX: number, faceZ: number): CFrame
	local pos = Build.Pos(room, x, 3, z)
	local look = Build.Pos(room, faceX, 3, faceZ)
	return CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
end

function Hub.Build(parent: Instance): HubRefs
	local room = Build.NewRoom(parent, "Hub", CFrame.new(0, 0, 0), W, D)
	local openings: { Build.Opening } = {}
	for _, x in ARCH_X do
		table.insert(openings, { side = "N", at = x, width = 12, height = 12 })
	end
	Build.Shell(room, { ceiling = true, ceilingTransparency = 0.55, openings = openings })

	-- Green wall bands and banners.
	Build.Box(room, "WallBand", W / 2, 0.15, W, 0.3, 1.2, { color = C.Green, y = 9.5, collide = false })
	-- North wall band runs between the arch openings only.
	local cursor = 0
	for _, x in ARCH_X do
		local a, b = cursor, x - 6.6
		Build.Box(
			room,
			"WallBand",
			(a + b) / 2,
			D - 0.15,
			b - a,
			0.3,
			1.2,
			{ color = C.Green, y = 9.5, collide = false }
		)
		cursor = x + 6.6
	end
	Build.Box(
		room,
		"WallBand",
		(cursor + W) / 2,
		D - 0.15,
		W - cursor,
		0.3,
		1.2,
		{ color = C.Green, y = 9.5, collide = false }
	)
	Build.Box(room, "WallBand", 0.15, D / 2, 0.3, D, 1.2, { color = C.Green, y = 9.5, collide = false })
	Build.Box(room, "WallBand", W - 0.15, D / 2, 0.3, D, 1.2, { color = C.Green, y = 9.5, collide = false })

	-- 1 · Spawn compass facing north.
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HUB-SPAWN-01"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 0.2, 6)
	spawn.CFrame = Build.At(room, 40, 0.1, 6)
	spawn.Color = C.Navy
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = room.model
	Build.Text(
		spawn,
		"★  R37 HOSPITALITY TRAINING HUB  ★",
		{ face = Enum.NormalId.Top, color = C.Gold, font = Enum.Font.FredokaOne }
	)

	-- 2–4 · Arches.
	local arches = {}
	for i, a in HubContent.Arches do
		table.insert(arches, arch(room, a, ARCH_X[i]))
	end

	-- First-time trail from spawn to the open arch, around the west end of the planter.
	trail(room, {
		Vector2.new(40, 9.5),
		Vector2.new(40, 20),
		Vector2.new(28, 25),
		Vector2.new(28, 45),
		Vector2.new(40, 52),
		Vector2.new(40, 60),
	})

	-- 5–6 · Cosmetics kiosk (GDD §7): try on at a stand, hold Buy at the till, equip at the stand.
	local kiosk = Instance.new("Model")
	kiosk.Name = "HUB-SHOP-01"
	kiosk.Parent = room.model
	local counter = Build.Box(room, "Counter", 10, 26, 14, 6, 3.5, { parent = kiosk, color = C.Green })
	Build.Box(room, "CounterTop", 10, 26, 14.4, 6.4, 0.3, { parent = kiosk, color = C.Cream, y = 3.5 })
	Build.Text(
		counter,
		"REWARDS KIOSK · try on · buy · equip",
		{ face = Enum.NormalId.Back, color = C.White, font = Enum.Font.FredokaOne, padding = 20 }
	)
	for _, x in { 3.6, 16.4 } do
		Build.Box(room, "AwningPost", x, 23.4, 0.5, 0.5, 9, { parent = kiosk, color = C.Gold })
	end
	local awning = Build.Box(room, "Awning", 10, 25, 15, 6, 0.6, { parent = kiosk, color = C.Green, y = 9 })
	Build.Text(awning, "🛍️  REWARDS", { face = Enum.NormalId.Top, color = C.White, font = Enum.Font.FredokaOne })
	-- Display: chef hat (COS-01) and golden name tag (COS-02).
	Build.Box(
		room,
		"HatBand",
		6,
		26,
		1.6,
		1.6,
		0.4,
		{ parent = kiosk, color = C.Green, y = 3.8, shape = Enum.PartType.Cylinder }
	)
	Build.Box(
		room,
		"Hat",
		6,
		26,
		1.6,
		2.2,
		2.2,
		{ parent = kiosk, color = C.White, y = 4.2, shape = Enum.PartType.Ball }
	)
	Build.Box(
		room,
		"NameTag",
		13,
		26,
		2.4,
		0.2,
		0.8,
		{ parent = kiosk, color = C.Gold, y = 4.2, material = Enum.Material.Metal }
	)

	local till = Build.Box(room, "Till", 10, 24, 1.6, 1.2, 1.2, { parent = kiosk, color = C.Navy, y = 3.8 })
	Build.Text(till, "BUY", { face = Enum.NormalId.Back, color = C.Gold, font = Enum.Font.FredokaOne })
	local tillAnchor = Build.Anchor(room, "TillPrompt", 10, 4, 22.2, kiosk)
	local tillPrompt =
		Build.Prompt(tillAnchor, { action = "Buy (hold)", object = "Till", hold = 0.6, distance = 6, enabled = true })
	local stands = {}
	for _, s in { { id = "COS-01", x = 6 }, { id = "COS-02", x = 14 } } do
		local anchor = Build.Anchor(room, s.id .. "Prompt", s.x, 4, 22.2, kiosk)
		stands[s.id] = Build.Prompt(anchor, { action = "Try on", object = s.id, distance = 6 })
	end

	-- 7 · Grand Slam board and personal records (stamps filled in by the client).
	local board = Build.Box(room, "HUB-BOARD-01", 70, 29, 16, 2, 9, { color = C.Navy, y = 1 })
	Build.Box(room, "BoardTrim", 70, 29, 16.6, 2.2, 0.4, { color = C.Gold, y = 10 })
	Build.Text(board, "GRAND SLAM\nClear all three jobs for +500 Gold", {
		face = Enum.NormalId.Back,
		color = C.Gold,
		font = Enum.Font.FredokaOne,
		padding = 30,
	})

	-- 8 · R37 three-leaf exhibit.
	local exhibit = Instance.new("Model")
	exhibit.Name = "HUB-INFO-01"
	exhibit.Parent = room.model
	for i, leaf in HubContent.Exhibit do
		-- Readers stand north of the exhibit looking south, so plan +X is on their left: leaf 1 goes east.
		local x = 75 - (i - 1) * 6
		local panel = Build.Box(room, "Leaf" .. i, x, 9, 5.8, 0.6, 7, { parent = exhibit, color = C.Cream, y = 1 })
		local header = Build.Box(
			room,
			"LeafHeader" .. i,
			x,
			9.35,
			5.8,
			0.1,
			1.2,
			{ parent = exhibit, color = C.Green, y = 6.8, collide = false }
		)
		Build.Text(
			header,
			leaf.title,
			{ face = Enum.NormalId.Front, color = C.White, font = Enum.Font.FredokaOne, padding = 4 }
		)
		local body = Build.Text(panel, leaf.body, {
			face = Enum.NormalId.Front,
			color = C.Navy,
			font = Enum.Font.GothamMedium,
			align = Enum.TextXAlignment.Left,
			ppu = 40,
			padding = 10,
		})
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 26
		limit.Parent = body
		-- Keep body text clear of the header strip.
		body.Size = UDim2.new(1, 0, 1, -50)
		body.Position = UDim2.fromOffset(0, 50)
	end
	local plaque =
		Build.Box(room, "PrototypeNotice", 69, 9, 18, 0.7, 0.8, { parent = exhibit, color = C.Navy, y = 0.1 })
	Build.Text(
		plaque,
		HubContent.PrototypeNotice,
		{ face = Enum.NormalId.Front, color = C.White, font = Enum.Font.Gotham }
	)

	-- 10 · Planted seating island.
	local island = Instance.new("Model")
	island.Name = "HUB-ISLAND-01"
	island.Parent = room.model
	Build.Box(room, "Base", 40, 35, 16, 10, 1.4, { parent = island, color = C.Wood })
	Build.Box(room, "Cushions", 40, 35, 16.2, 10.2, 0.4, { parent = island, color = C.Green, y = 1.4 })
	Build.Box(room, "Planter", 40, 35, 11, 5, 2.6, { parent = island, color = C.Cream, y = 1.4 })
	for _, x in { 36, 40, 44 } do
		Build.Box(
			room,
			"Fern",
			x,
			35,
			3.4,
			3.4,
			3.4,
			{ parent = island, color = C.Plant, shape = Enum.PartType.Ball, y = 3, material = Enum.Material.Grass }
		)
	end
	for _, s in { { 34, 29.6, 180 }, { 46, 29.6, 180 }, { 34, 40.4, 0 }, { 46, 40.4, 0 } } do
		local seat = Instance.new("Seat")
		seat.Name = "Seat"
		seat.Anchored = true
		seat.Size = Vector3.new(3, 0.4, 1.6)
		seat.Transparency = 1
		seat.CFrame = Build.At(room, s[1], 1.6, s[2]) * CFrame.Angles(0, math.rad(s[3]), 0)
		seat.Parent = island
	end

	-- Corner plants and the main (decorative) entrance.
	for _, p in { { 3, 3 }, { 77, 3 }, { 3, 61 }, { 77, 61 }, { 27, 61 }, { 53, 61 } } do
		Build.Plant(room, p[1], p[2], 1.2)
	end
	local mainDoor = Build.Box(room, "MainEntrance", 40, 0.2, 12, 0.4, 11, { color = C.Gold, collide = false })
	mainDoor.Material = Enum.Material.Glass
	mainDoor.Transparency = 0.3

	-- NPC spots (NPCs are spawned by the server Hub service).
	local keeperSpot = npcSpot(room, 10, 30.5, 10, 20)
	local tutorSpot = npcSpot(room, 57, 11, 57, 20)
	local keeperAnchor = Build.Anchor(room, "KeeperPrompt", 2.2, 3.5, 24)
	local tutorAnchor = Build.Anchor(room, "TutorPrompt", 57, 3, 12)
	local keeperPrompt = Build.Prompt(keeperAnchor, { action = "Talk", object = "Shop keeper", distance = 8 })
	local tutorPrompt = Build.Prompt(tutorAnchor, { action = "Ask about R37", object = "RP lecturer", distance = 8 })

	return {
		room = room,
		spawn = spawn,
		arrival = Build.At(room, 40, 3, 7),
		arches = arches,
		keeperSpot = keeperSpot,
		tutorSpot = tutorSpot,
		keeperPrompt = keeperPrompt,
		tutorPrompt = tutorPrompt,
		board = board,
		shop = { stands = stands, till = tillPrompt },
	}
end

return Hub
