--!strict
-- The Pass · H308 (docs/GDD.md §4, plates 02 and 06). Interior 48 × 40.
-- Four wall stations (grill and fryer west, stove and prep east), each with ingredient bins and two cooking slots
-- (A and B) on its working face; the pass with seven ticket positions; an eight-spot shelf; head chef walkway;
-- VIP visit spot and hatch; clock-in door.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(script.Parent.Build)
local KitchenContent = require(ReplicatedStorage.Shared.Content.Kitchen)

local C = Build.Colors

export type Bin = { food: string, part: Part, prompt: ProximityPrompt }
export type Slot = { label: string, part: Part, prompt: ProximityPrompt, ring: Part }
export type Station = { name: string, model: Model, bins: { Bin }, slots: { Slot } }
export type PassSpot = { index: number, plate: Part, paper: Part, prompt: ProximityPrompt }
export type ShelfSpot = { index: number, part: Part, prompt: ProximityPrompt }

export type KitchenRefs = {
	room: Build.Room,
	entryPrompt: ProximityPrompt,
	playerSpawn: CFrame,
	stations: { [string]: Station },
	pass: { PassSpot },
	shelf: { ShelfSpot },
	chefPath: { Vector3 },
	chefSpot: CFrame,
	vipSpot: CFrame,
	hatchInside: Vector3,
	hatchOutside: Vector3,
	boardLabel: TextLabel,
	npcFolder: Folder,
	itemFolder: Folder,
}

local Room = {}

local W, D = 48, 40

-- Station layout: centre (x, z), the side its working face looks at, and its foods in bin order.
local STATIONS = {
	{ name = "Grill", x = 4, z = 26, face = 1 },
	{ name = "Fryer", x = 4, z = 12, face = 1 },
	{ name = "Stove", x = 44, z = 26, face = -1 },
	{ name = "Prep", x = 44, z = 12, face = -1 },
}

local function foodsAt(station: string): { KitchenContent.Food }
	local list = {}
	for _, f in KitchenContent.Foods do
		if f.station == station then
			table.insert(list, f)
		end
	end
	return list
end

local function buildStation(room: Build.Room, spec: typeof(STATIONS[1])): Station
	local m = Instance.new("Model")
	m.Name = `KIT-{string.upper(spec.name)}-01`
	m.Parent = room.model
	local color = if spec.name == "Prep" then C.Wood else C.Steel
	Build.Box(room, "Body", spec.x, spec.z, 6, 10, 3.3, { parent = m, color = color, material = Enum.Material.Metal })
	Build.Box(
		room,
		"Top",
		spec.x,
		spec.z,
		6.2,
		10.2,
		0.25,
		{ parent = m, color = C.Cream, y = 3.3, material = Enum.Material.SmoothPlastic }
	)
	-- Hood and sign on the wall behind.
	local signX = spec.x - spec.face * 2.6
	local sign =
		Build.Box(room, "Sign", signX, spec.z, 0.3, 6, 1.6, { parent = m, color = C.Navy, y = 8, collide = false })
	Build.Text(sign, KitchenContent.StationTitles[spec.name], {
		face = if spec.face > 0 then Enum.NormalId.Right else Enum.NormalId.Left,
		color = C.White,
		font = Enum.Font.FredokaOne,
		padding = 6,
	})

	-- Five positions along the working edge: bin, slot A, bin, slot B, bin (2-food stations leave the middle bin
	-- empty and put a station plaque there).
	local zs = { spec.z - 4.5, spec.z - 2.25, spec.z, spec.z + 2.25, spec.z + 4.5 }
	local edgeX = spec.x + spec.face * 1.6
	local promptX = spec.x + spec.face * 3.6
	local foods = foodsAt(spec.name)
	local binZ = if #foods == 3 then { zs[1], zs[3], zs[5] } else { zs[1], zs[5] }
	local bins: { Bin } = {}
	for i, food in foods do
		local tub =
			Build.Box(room, "Bin_" .. food.id, edgeX, binZ[i], 1.8, 1.6, 0.9, { parent = m, color = C.White, y = 3.55 })
		Build.Box(
			room,
			"Food_" .. food.id,
			edgeX,
			binZ[i],
			1.5,
			1.3,
			0.25,
			{ parent = m, color = food.color, y = 4.3, collide = false }
		)
		local label = Build.Box(
			room,
			"BinLabel_" .. food.id,
			edgeX + spec.face * 0.95,
			binZ[i],
			0.1,
			1.6,
			0.7,
			{ parent = m, color = C.Cream, y = 2.4, collide = false }
		)
		Build.Text(label, `{food.icon} {food.name}`, {
			face = if spec.face > 0 then Enum.NormalId.Right else Enum.NormalId.Left,
			color = C.Navy,
			font = Enum.Font.GothamBold,
			padding = 4,
		})
		local anchor = Build.Anchor(room, "BinPrompt_" .. food.id, promptX, 4, binZ[i], m)
		local prompt = Build.Prompt(anchor, { action = "Take", object = `{food.icon} {food.name}`, distance = 5 })
		table.insert(bins, { food = food.id, part = tub, prompt = prompt })
	end
	if #foods == 2 then
		local plaque = Build.Box(room, "Plaque", edgeX, zs[3], 1.2, 1.2, 0.3, { parent = m, color = C.Gold, y = 3.55 })
		plaque.Material = Enum.Material.Metal
	end

	local slots: { Slot } = {}
	for i, label in { "A", "B" } do
		local z = if i == 1 then zs[2] else zs[4]
		local pan = Build.Box(
			room,
			"Slot" .. label,
			edgeX,
			z,
			1.8,
			1.8,
			0.3,
			{ parent = m, color = Color3.fromRGB(40, 40, 46), y = 3.55, material = Enum.Material.Metal }
		)
		-- Status ring above the slot: grey idle, orange cooking, green ready, black burnt (client animates).
		local ring = Build.Box(room, "Ring" .. label, edgeX, z, 0.2, 1.6, 1.6, {
			parent = m,
			color = Color3.fromRGB(150, 150, 150),
			y = 6.2,
			collide = false,
			shape = Enum.PartType.Cylinder,
		})
		ring.CFrame = Build.At(room, edgeX, 6.2, z) * CFrame.Angles(0, 0, math.rad(90))
		ring.Transparency = 0.2
		local anchor = Build.Anchor(room, "SlotPrompt" .. label, promptX, 4, z, m)
		local prompt = Build.Prompt(
			anchor,
			{ action = "Start cooking", object = `{spec.name} slot {label}`, distance = 5, key = Enum.KeyCode.F }
		)
		-- Slots use their own key (F / gamepad Y) so a bin and the slot beside it can both show at once.
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		table.insert(slots, { label = label, part = pan, prompt = prompt, ring = ring })
	end
	return { name = spec.name, model = m, bins = bins, slots = slots }
end

function Room.Build(parent: Instance, name: string, origin: CFrame): KitchenRefs
	local room = Build.NewRoom(parent, name, origin, W, D)
	Build.Shell(room, {
		ceiling = true,
		floor = Color3.fromRGB(226, 222, 210),
		openings = {
			{ side = "S", at = 24, width = 12, height = 12 }, -- KIT-ENTRY-01
			{ side = "E", at = 36, width = 4, height = 9 }, -- KIT-HATCH-01 (VIP service entrance)
		},
	})
	local entry = Build.Box(room, "KIT-ENTRY-01", 24, -0.3, 12, 0.4, 12, { color = C.Green })
	Build.Text(
		entry,
		"THE PASS · H308",
		{ face = Enum.NormalId.Front, color = C.White, font = Enum.Font.FredokaOne, padding = 30 }
	)
	local hatch = Build.Box(room, "KIT-HATCH-01", W + 0.3, 36, 0.4, 4, 9, { color = C.Gold })
	hatch.Transparency = 0.5
	hatch.CanCollide = false

	-- Floor safety line marking the clock-in threshold.
	Build.Decal(room, "ClockInLine", 24, 3, 12, 0.4, C.Gold)

	local stations = {}
	for _, spec in STATIONS do
		stations[spec.name] = buildStation(room, spec)
	end

	-- 5 · The pass: plates on the counter, paper tickets on a rail above.
	local passModel = Instance.new("Model")
	passModel.Name = "KIT-PASS-01"
	passModel.Parent = room.model
	Build.Box(room, "Body", 24, 29, 18, 5, 3.3, { parent = passModel, color = C.Steel, material = Enum.Material.Metal })
	Build.Box(room, "Top", 24, 29, 18.2, 5.2, 0.25, { parent = passModel, color = C.Cream, y = 3.3 })
	Build.Box(
		room,
		"Rail",
		24,
		28,
		18,
		0.2,
		0.2,
		{ parent = passModel, color = C.Gold, y = 7.6, material = Enum.Material.Metal }
	)
	for _, x in { 15.4, 32.6 } do
		Build.Box(room, "RailPost", x, 28, 0.3, 0.3, 4.3, { parent = passModel, color = C.Gold, y = 3.55 })
	end
	local pass: { PassSpot } = {}
	for i = 1, 7 do
		local x = 16.5 + (i - 1) * 2.5
		local plate = Build.Box(
			room,
			"Plate" .. i,
			x,
			27.6,
			1.8,
			1.8,
			0.15,
			{ parent = passModel, color = C.White, y = 3.55, shape = Enum.PartType.Cylinder }
		)
		plate.CFrame = Build.At(room, x, 3.63, 27.6) * CFrame.Angles(0, 0, math.rad(90))
		plate.Size = Vector3.new(0.15, 1.8, 1.8)
		plate.Transparency = 1
		local paper = Build.Box(
			room,
			"Ticket" .. i,
			x,
			27.9,
			2.2,
			0.05,
			2.6,
			{ parent = passModel, color = Color3.fromRGB(252, 250, 240), y = 4.9, collide = false }
		)
		paper.Transparency = 1
		local anchor = Build.Anchor(room, "PassPrompt" .. i, x, 4, 25.6, passModel)
		local prompt = Build.Prompt(anchor, { action = "Plate", object = `Ticket {i}`, distance = 4, enabled = false })
		table.insert(pass, { index = i, plate = plate, paper = paper, prompt = prompt })
	end

	-- 6 · Shelf: two rows of four numbered trays.
	local shelfModel = Instance.new("Model")
	shelfModel.Name = "KIT-SHELF-01"
	shelfModel.Parent = room.model
	Build.Box(room, "Body", 24, 14, 10, 4, 3.3, { parent = shelfModel, color = C.Wood })
	local shelf: { ShelfSpot } = {}
	for row = 1, 2 do
		for col = 1, 4 do
			local i = (row - 1) * 4 + col
			local x = 20.25 + (col - 1) * 2.5
			local z = if row == 1 then 13 else 15
			local tray =
				Build.Box(room, "Tray" .. i, x, z, 2.1, 1.7, 0.2, { parent = shelfModel, color = C.Cream, y = 3.3 })
			local num = Build.Box(
				room,
				"Num" .. i,
				x,
				z,
				0.8,
				0.8,
				0.05,
				{ parent = shelfModel, color = C.Navy, y = 3.5, collide = false }
			)
			Build.Text(
				num,
				tostring(i),
				{ face = Enum.NormalId.Top, color = C.White, font = Enum.Font.FredokaOne, padding = 2 }
			)
			local anchor = Build.Anchor(room, "ShelfPrompt" .. i, x, 4, if row == 1 then 11 else 17, shelfModel)
			local prompt = Build.Prompt(anchor, { action = "Leave", object = `Shelf {i}`, distance = 4 })
			table.insert(shelf, { index = i, part = tray, prompt = prompt })
		end
	end

	-- Board on the north wall: time, score, streak, VIPs.
	local board = Build.Box(room, "KIT-BOARD-01", 24, D - 0.6, 16, 0.4, 3.4, { color = C.Navy, y = 9.5 })
	local boardLabel = Build.Text(board, "THE PASS · H308 · clock in at the door", {
		face = Enum.NormalId.Back,
		color = C.White,
		font = Enum.Font.FredokaOne,
		padding = 20,
	})

	Build.Plant(room, 2.5, 37.5, 1)
	Build.Plant(room, 2.5, 2.5, 1)
	Build.Plant(room, 45.5, 2.5, 1)

	local entryAnchor = Build.Anchor(room, "EntryPrompt", 24, 4, 3)
	local entryPrompt = Build.Prompt(entryAnchor, { action = "Clock in", object = "The Pass", distance = 8 })

	local npcFolder = Instance.new("Folder")
	npcFolder.Name = "Npcs"
	npcFolder.Parent = room.model
	local itemFolder = Instance.new("Folder")
	itemFolder.Name = "Items"
	itemFolder.Parent = room.model

	local vipPos = Build.Pos(room, 33, 3, 36)
	return {
		room = room,
		entryPrompt = entryPrompt,
		playerSpawn = Build.At(room, 24, 3, 7),
		stations = stations,
		pass = pass,
		shelf = shelf,
		chefPath = { Build.Pos(room, 10, 3, 35), Build.Pos(room, 17, 3, 35) },
		chefSpot = CFrame.lookAt(Build.Pos(room, 12, 3, 35), Build.Pos(room, 12, 3, 20)),
		vipSpot = CFrame.lookAt(vipPos, Build.Pos(room, 33, 3, 20)),
		hatchInside = Build.Pos(room, 45, 3, 36),
		hatchOutside = Build.Pos(room, 51, 3, 36),
		boardLabel = boardLabel,
		npcFolder = npcFolder,
		itemFolder = itemFolder,
	}
end

return Room
