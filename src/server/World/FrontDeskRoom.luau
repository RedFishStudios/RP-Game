--!strict
-- Front Desk lobby (docs/GDD.md §5, plates 03 and 07). Interior 64 × 52 studs.
-- Deviation from the GDD table: desks are 10 wide (not 12) so the walkways between them are 8 studs
-- instead of 6 (the GDD's own minimum circulation is 10; 8 is the most three desks at these centres allow).
-- Guests stand on the south (entrance) side of the desks at z 28, staff on the north side at z 36.

local Build = require(script.Parent.Build)

local C = Build.Colors

export type DeskRef = {
	letter: string,
	x: number,
	model: Model,
	stations: { [string]: { part: BasePart, prompt: ProximityPrompt } }, -- Bell, KeyRack, Folio, Phone, Guest
	glow: { [string]: Highlight },
	closedSign: BasePart,
	guestSpot: CFrame, -- where the guest stands at the counter, facing the desk
	staffSpot: Vector3,
	propSpot: CFrame, -- incident prop on the stage for this desk
}

export type FrontDeskRefs = {
	room: Build.Room,
	entryPrompt: ProximityPrompt,
	playerSpawn: CFrame,
	desks: { [string]: DeskRef },
	deskOrder: { string }, -- claim order: centre first, then A and C
	guestDoor: Vector3,
	queueSpots: { Vector3 }, -- [1] is the queue head
	exitPath: { Vector3 }, -- from the counter area to the lift lobby exit
	exitPoint: Vector3,
	boardLabel: TextLabel,
	guestFolder: Folder,
	propFolder: Folder,
}

local Room = {}

local W, D = 64, 52
local DESK_Z = 32
local DESKS: { [string]: number } = { A = 14, B = 32, C = 50 }
local PROP_X: { [string]: number } = { A = 45, B = 49, C = 53 }

local function station(
	room: Build.Room,
	desk: Model,
	name: string,
	x: number,
	y: number,
	z: number,
	action: string,
	object: string
)
	local anchor = Build.Anchor(room, name .. "Prompt", x, y, z, desk)
	local prompt = Build.Prompt(anchor, { action = action, object = object, enabled = false })
	prompt.Name = name
	return anchor, prompt
end

local function glow(target: Instance): Highlight
	local h = Instance.new("Highlight")
	h.FillColor = C.Green
	h.FillTransparency = 0.55
	h.OutlineColor = C.Green
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = target
	return h
end

local function buildDesk(room: Build.Room, letter: string, dx: number): DeskRef
	local m = Instance.new("Model")
	m.Name = `FD-DESK-0{if letter == "A" then 1 elseif letter == "B" then 2 else 3}`
	m.Parent = room.model
	local body = Build.Box(room, "Body", dx, DESK_Z, 10, 4, 3.3, { parent = m, color = C.Wood })
	Build.Box(
		room,
		"Top",
		dx,
		DESK_Z,
		10.4,
		4.4,
		0.25,
		{ parent = m, color = C.Cream, y = 3.3, material = Enum.Material.Marble }
	)
	Build.Box(room, "GoldBase", dx, DESK_Z, 10.2, 4.2, 0.3, { parent = m, color = C.Gold, collide = false })
	-- Desk letter on the guest-facing (south) side.
	local plate = Build.Box(
		room,
		"Letter",
		dx,
		DESK_Z - 2.05,
		3,
		0.1,
		1.6,
		{ parent = m, color = C.Navy, y = 1.2, collide = false }
	)
	Build.Text(plate, letter, { face = Enum.NormalId.Back, color = C.White, font = Enum.Font.FredokaOne, padding = 2 })
	body.Name = "Body"

	local top = 3.55
	-- Key rack (staff's left = +X), folio centre, phone right (−X), bell at the staff edge.
	local rack = Instance.new("Model")
	rack.Name = "KEY-RACK"
	rack.Parent = m
	Build.Box(room, "Board", dx + 3.3, DESK_Z + 0.4, 2.6, 0.3, 1.8, { parent = rack, color = C.Navy, y = top })
	local keyColors = { C.Red, C.Gold, C.Green, Color3.fromRGB(80, 140, 220) }
	for i, col in keyColors do
		Build.Box(
			room,
			"Key" .. i,
			dx + 2.4 + (i - 1) * 0.6,
			DESK_Z + 0.2,
			0.3,
			0.15,
			0.7,
			{ parent = rack, color = col, y = top + 0.6, collide = false }
		)
	end
	local folio = Instance.new("Model")
	folio.Name = "FOLIO"
	folio.Parent = m
	Build.Box(room, "Printer", dx, DESK_Z + 0.9, 1.6, 1.2, 0.8, { parent = folio, color = C.Steel, y = top })
	Build.Box(
		room,
		"Bill",
		dx,
		DESK_Z - 0.2,
		1.4,
		1.0,
		0.06,
		{ parent = folio, color = C.White, y = top, collide = false }
	)
	local phone = Instance.new("Model")
	phone.Name = "PHONE"
	phone.Parent = m
	Build.Box(room, "Base", dx - 3.3, DESK_Z + 0.3, 1.4, 1.2, 0.4, { parent = phone, color = C.Navy, y = top })
	Build.Box(
		room,
		"Receiver",
		dx - 3.3,
		DESK_Z + 0.3,
		1.6,
		0.4,
		0.3,
		{ parent = phone, color = C.Navy, y = top + 0.4 }
	)
	local bell = Build.Box(room, "BELL", dx + 1.4, DESK_Z + 1.5, 0.8, 0.8, 0.8, {
		parent = m,
		color = C.Gold,
		material = Enum.Material.Metal,
		shape = Enum.PartType.Ball,
		y = top - 0.3,
	})
	Build.Box(room, "Lamp", dx - 1.6, DESK_Z + 1.4, 0.5, 0.5, 1.6, { parent = m, color = C.Gold, y = top })

	local closed =
		Build.Box(room, "ClosedSign", dx, DESK_Z, 4, 0.2, 1.4, { parent = m, color = C.Red, y = top, collide = false })
	Build.Text(
		closed,
		"CLOSED",
		{ face = Enum.NormalId.Back, color = C.White, font = Enum.Font.FredokaOne, padding = 4 }
	)
	Build.Text(
		closed,
		"CLOSED",
		{ face = Enum.NormalId.Front, color = C.White, font = Enum.Font.FredokaOne, padding = 4 }
	)

	local stations = {}
	local glows = {}
	local function add(name: string, part: BasePart, prompt: ProximityPrompt, glowTarget: Instance)
		stations[name] = { part = part, prompt = prompt }
		glows[name] = glow(glowTarget)
	end
	local a, p = station(room, m, "Bell", dx + 1.4, top + 0.6, DESK_Z + 1.6, "Call next guest", `Desk {letter}`)
	add("Bell", a, p, bell)
	a, p = station(room, m, "KeyRack", dx + 3.3, top + 1, DESK_Z + 0.6, "Give key", "Key rack")
	add("KeyRack", a, p, rack)
	a, p = station(room, m, "Folio", dx, top + 0.4, DESK_Z + 0.2, "Present bill", "Folio")
	add("Folio", a, p, folio)
	a, p = station(room, m, "Phone", dx - 3.3, top + 0.6, DESK_Z + 0.4, "Transfer call", "Desk phone")
	add("Phone", a, p, phone)
	a, p = station(room, m, "Guest", dx, top + 1.2, DESK_Z - 1.2, "Respond", "Guest")
	add("Guest", a, p, plate)

	local guestPos = Build.Pos(room, dx, 3, DESK_Z - 4)
	local facing = Build.Pos(room, dx, 3, DESK_Z)
	return {
		letter = letter,
		x = dx,
		model = m,
		stations = stations,
		glow = glows,
		closedSign = closed,
		guestSpot = CFrame.lookAt(guestPos, facing),
		staffSpot = Build.Pos(room, dx, 3, DESK_Z + 4),
		propSpot = Build.At(room, PROP_X[letter], 1, 10),
	}
end

function Room.Build(parent: Instance, name: string, origin: CFrame): FrontDeskRefs
	local room = Build.NewRoom(parent, name, origin, W, D)
	Build.Shell(room, {
		ceiling = true,
		openings = {
			{ side = "S", at = 32, width = 12, height = 12 }, -- FD-ENTRY-01 staff entrance
			{ side = "W", at = 11, width = 10, height = 12 }, -- FD-DOOR-01 guest arrivals
			{ side = "E", at = 21, width = 10, height = 12 }, -- FD-EXIT-01 lift lobby
		},
	})
	-- Close each opening with a door panel so nobody walks into the void.
	local entry = Build.Box(room, "FD-ENTRY-01", 32, -0.3, 12, 0.4, 12, { color = C.Green })
	Build.Text(
		entry,
		"🏛️ RETURN TO CAMPUS",
		{ face = Enum.NormalId.Front, color = C.White, font = Enum.Font.FredokaOne, padding = 60 }
	)
	local guestDoor = Build.Box(
		room,
		"FD-DOOR-01",
		-0.3,
		11,
		0.4,
		10,
		12,
		{ color = C.Gold, transparency = 0.35, material = Enum.Material.Glass }
	)
	Build.Text(
		guestDoor,
		"🧳 GUEST ENTRANCE",
		{ face = Enum.NormalId.Right, color = C.Navy, font = Enum.Font.FredokaOne, padding = 60 }
	)
	local exitDoor =
		Build.Box(room, "FD-EXIT-01", W + 0.3, 21, 0.4, 10, 12, { color = C.Steel, material = Enum.Material.Metal })
	Build.Text(
		exitDoor,
		"🛗 LIFTS",
		{ face = Enum.NormalId.Left, color = C.Navy, font = Enum.Font.FredokaOne, padding = 60 }
	)

	-- Green wall panels behind reception.
	Build.Box(room, "FeatureWall", 32, D - 0.15, 60, 0.3, 14, { color = C.Green, y = 1, collide = false })

	-- 10 · Day / satisfaction board on the north wall.
	local board = Build.Box(room, "FD-BOARD-01", 32, D - 0.5, 20, 0.6, 5, { color = C.Navy, y = 9 })
	Build.Box(room, "BoardTrim", 32, D - 0.4, 20.6, 0.6, 5.6, { color = C.Gold, y = 8.7, collide = false })
	local boardLabel = Build.Text(
		board,
		"FRONT DESK · H202 + H307",
		{ face = Enum.NormalId.Back, color = C.White, font = Enum.Font.FredokaOne, padding = 30 }
	)

	-- 2–4 · Reception desks.
	local desks = {}
	for letter, dx in DESKS do
		desks[letter] = buildDesk(room, letter, dx)
	end

	-- 6 · Queue floor dots along z 16, head at (25, 21).
	local queuePlan = {
		Vector2.new(25, 21),
		Vector2.new(21, 16),
		Vector2.new(17, 16),
		Vector2.new(13, 16),
		Vector2.new(9, 16),
		Vector2.new(5, 16),
	}
	local queueSpots = {}
	for _, p in queuePlan do
		table.insert(queueSpots, Build.Pos(room, p.X, 3, p.Y))
		local dot = Build.Decal(room, "FD-LINE-01", p.X, p.Y, 1.6, 1.6, C.Green, { shape = Enum.PartType.Cylinder })
		dot.Size = Vector3.new(0.05, 1.6, 1.6)
		dot.CFrame = Build.At(room, p.X, 0.03, p.Y) * CFrame.Angles(0, 0, math.rad(90))
	end
	local rope = Build.Decal(room, "QueueGuide", 15, 13.6, 24, 0.3, C.Gold)
	rope.Transparency = 0.2

	-- 8 · Incident stage.
	local stage = Build.Box(room, "FD-STAGE-01", 49, 10, 12, 8, 1, { color = C.Gold })
	Build.Box(room, "StageTop", 49, 10, 11, 7, 0.1, { color = C.Green, y = 1, material = Enum.Material.Grass })
	local stageSign = Build.Box(room, "StageSign", 49, 5.9, 12, 0.2, 0.9, { color = C.Navy, y = 0.05, collide = false })
	Build.Text(stageSign, "INCIDENT", { face = Enum.NormalId.Back, color = C.White, font = Enum.Font.FredokaOne })
	local _ = stage

	-- Lobby decor.
	Build.Box(room, "Sofa", 4, 27, 3, 8, 2, { color = C.Cream })
	Build.Box(room, "SofaBack", 2.8, 27, 0.8, 8, 3.4, { color = C.Cream })
	for _, p in { { 3, 3 }, { 61, 3 }, { 3, 49 }, { 61, 49 }, { 61, 31 }, { 3, 20 } } do
		Build.Plant(room, p[1], p[2], 1.3)
	end
	for _, x in { 23, 41 } do
		Build.Plant(room, x, 34, 0.8)
	end

	-- Far enough from the wall to stay on screen: prompts hide when off-screen and the camera pins to this wall.
	local entryAnchor = Build.Anchor(room, "EntryPrompt", 32, 4, 3)
	local entryPrompt =
		Build.Prompt(entryAnchor, { action = "Return to campus", object = "Staff entrance", distance = 8 })

	local guestFolder = Instance.new("Folder")
	guestFolder.Name = "Guests"
	guestFolder.Parent = room.model
	local propFolder = Instance.new("Folder")
	propFolder.Name = "Props"
	propFolder.Parent = room.model

	return {
		room = room,
		entryPrompt = entryPrompt,
		playerSpawn = Build.At(room, 32, 3, 9),
		desks = desks,
		deskOrder = { "B", "A", "C" },
		guestDoor = Build.Pos(room, 2.5, 3, 11),
		queueSpots = queueSpots,
		exitPath = { Build.Pos(room, 40, 3, 21) },
		exitPoint = Build.Pos(room, 62.5, 3, 21),
		boardLabel = boardLabel,
		guestFolder = guestFolder,
		propFolder = propFolder,
	}
end

return Room
