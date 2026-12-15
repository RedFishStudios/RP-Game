--!strict
-- Revenue Office · H323 (docs/GDD.md §6, plates 04 and 08). Interior 40 × 36.
-- Assignment drum, hiring folder, terminal desk and chair, the 10 × 10 window model of the hotel, the
-- Friday-first event calendar, the visiting lecturer, and the entrance.

local Build = require(script.Parent.Build)

local C = Build.Colors

export type RevenueRefs = {
	room: Build.Room,
	entryPrompt: ProximityPrompt,
	playerSpawn: CFrame,
	drumPrompt: ProximityPrompt,
	drum: BasePart,
	drumLabel: TextLabel,
	filePrompt: ProximityPrompt,
	seatPrompt: ProximityPrompt,
	seatSpot: CFrame,
	modelLabel: TextLabel,
	windows: { Part }, -- 100, row-major from the top-left as seen from the desk
	calendar: { TextLabel }, -- 7 day tiles, Friday first
	calendarTiles: { Part },
	screenLabel: TextLabel,
	tutorSpot: CFrame,
	tutorPrompt: ProximityPrompt,
	npcFolder: Folder,
}

local Room = {}

local W, D = 40, 36

Room.WINDOW_DARK = Color3.fromRGB(52, 58, 72)
Room.WINDOW_GOLD = Color3.fromRGB(255, 200, 70)
Room.WINDOW_BLUE = Color3.fromRGB(70, 140, 235)

function Room.Build(parent: Instance, name: string, origin: CFrame): RevenueRefs
	local room = Build.NewRoom(parent, name, origin, W, D)
	Build.Shell(room, {
		ceiling = true,
		floor = Color3.fromRGB(236, 230, 214),
		openings = { { side = "S", at = 20, width = 12, height = 12 } },
	})
	local entry = Build.Box(room, "REV-ENTRY-01", 20, -0.3, 12, 0.4, 12, { color = C.Green })
	Build.Text(entry, "REVENUE OFFICE · H323", {
		face = Enum.NormalId.Front,
		color = C.White,
		font = Enum.Font.FredokaOne,
		padding = 30,
	})

	-- 2 · Assignment drum: a wheel on a frame with a lever.
	local reel = Instance.new("Model")
	reel.Name = "REV-REEL-01"
	reel.Parent = room.model
	Build.Box(room, "Frame", 5, 23, 6, 4, 2, { parent = reel, color = C.Navy })
	local drum = Build.Box(
		room,
		"Drum",
		5,
		23,
		5,
		3.6,
		3.6,
		{ parent = reel, color = C.Gold, y = 4.2, shape = Enum.PartType.Cylinder, material = Enum.Material.Metal }
	)
	drum.Size = Vector3.new(4.6, 4.4, 4.4)
	drum.CFrame = Build.At(room, 5, 4.4, 23)
	local drumFace =
		Build.Box(room, "Crest", 7.4, 23, 0.1, 3, 3, { parent = reel, color = C.Navy, y = 2.9, collide = false })
	local drumLabel =
		Build.Text(drumFace, "?", { face = Enum.NormalId.Right, color = C.Gold, font = Enum.Font.FredokaOne })
	Build.Box(room, "Lever", 8.2, 21, 0.4, 0.4, 3, { parent = reel, color = C.Red, y = 2 })
	local drumAnchor = Build.Anchor(room, "DrumPrompt", 9, 4, 22, reel)
	local drumPrompt = Build.Prompt(drumAnchor, { action = "Draw hotel", object = "Assignment drum", hold = 0.3 })

	-- 3 · Filing cabinet with the hiring letter (locked until a hotel is drawn).
	local file = Instance.new("Model")
	file.Name = "REV-FILE-01"
	file.Parent = room.model
	Build.Box(room, "Cabinet", 5, 10, 6, 4, 3.3, { parent = file, color = C.Wood })
	Build.Box(room, "Folder", 5, 10, 2.4, 1.8, 0.2, { parent = file, color = C.Red, y = 3.3 })
	local fileAnchor = Build.Anchor(room, "FilePrompt", 9, 4, 10, file)
	local filePrompt = Build.Prompt(fileAnchor, { action = "Read offer", object = "Hiring letter", enabled = false })

	-- 4/5 · Desk with terminal, and the operator chair.
	local desk = Instance.new("Model")
	desk.Name = "REV-DESK-01"
	desk.Parent = room.model
	Build.Box(room, "Body", 20, 22, 12, 5, 3.3, { parent = desk, color = C.Wood })
	Build.Box(room, "Top", 20, 22, 12.2, 5.2, 0.25, { parent = desk, color = C.Cream, y = 3.3 })
	local screen = Build.Box(room, "Screen", 20, 22.6, 4.4, 0.3, 2.6, { parent = desk, color = C.Navy, y = 3.8 })
	local screenLabel = Build.Text(screen, "H323 · draw a hotel to begin", {
		face = Enum.NormalId.Back,
		color = C.White,
		font = Enum.Font.GothamBold,
		padding = 8,
	})
	local seat = Instance.new("Model")
	seat.Name = "REV-SEAT-01"
	seat.Parent = room.model
	Build.Box(room, "Base", 20, 17, 3, 3, 1.8, { parent = seat, color = C.Navy })
	-- Low back so the camera behind a seated player still sees the model.
	Build.Box(room, "Back", 20, 15.7, 3, 0.4, 0.9, { parent = seat, color = C.Navy, y = 1.8 })
	local seatAnchor = Build.Anchor(room, "SeatPrompt", 20, 4, 18.5, seat)
	local seatPrompt = Build.Prompt(seatAnchor, { action = "Sit and price", object = "Terminal", enabled = false })

	-- 6 · The building model: 10 × 10 windows facing the desk.
	local model = Instance.new("Model")
	model.Name = "REV-MODEL-01"
	model.Parent = room.model
	Build.Box(room, "Facade", 20, 33.5, 20, 3, 11, { parent = model, color = Color3.fromRGB(225, 220, 205) })
	local sign = Build.Box(room, "Sign", 20, 31.9, 14, 0.2, 1.4, { parent = model, color = C.Navy, y = 11.3 })
	local modelLabel =
		Build.Text(sign, "YOUR HOTEL", { face = Enum.NormalId.Back, color = C.Gold, font = Enum.Font.FredokaOne })
	local windows: { Part } = {}
	for row = 1, 10 do
		for col = 1, 10 do
			local x = 20 - 8.55 + (col - 1) * 1.9
			local y = 10.1 - (row - 1) * 1.0
			local w = Build.Box(
				room,
				`Window{row}_{col}`,
				x,
				31.95,
				1.5,
				0.1,
				0.75,
				{ parent = model, color = Room.WINDOW_DARK, y = y - 0.375, collide = false }
			)
			w.Material = Enum.Material.Neon
			w.Transparency = 0.6
			table.insert(windows, w)
		end
	end

	-- 7 · Event calendar on the east side, facing the desk area.
	local cal = Instance.new("Model")
	cal.Name = "REV-CAL-01"
	cal.Parent = room.model
	Build.Box(room, "Board", 35, 23, 7, 2, 6, { parent = cal, color = C.Cream })
	local calendar: { TextLabel } = {}
	local tiles: { Part } = {}
	-- Day tiles on the south face (the side the player sees from the desk and the door).
	for i = 1, 7 do
		local x = 35 - 3 + (i - 1) * 1
		local tile = Build.Box(
			room,
			"Day" .. i,
			x,
			21.95,
			0.92,
			0.1,
			3.8,
			{ parent = cal, color = C.White, y = 0.9, collide = false }
		)
		local label = Build.Text(tile, "", {
			face = Enum.NormalId.Back,
			color = C.Navy,
			font = Enum.Font.GothamBold,
			padding = 2,
		})
		table.insert(calendar, label)
		table.insert(tiles, tile)
	end
	local calTitle =
		Build.Box(room, "Title", 35, 21.95, 7, 0.1, 0.9, { parent = cal, color = C.Navy, y = 4.9, collide = false })
	Build.Text(calTitle, "THIS WEEK", { face = Enum.NormalId.Back, color = C.White, font = Enum.Font.FredokaOne })

	Build.Plant(room, 2.5, 33.5, 1)
	Build.Plant(room, 37.5, 33.5, 1)
	Build.Plant(room, 37.5, 2.5, 1)

	local entryAnchor = Build.Anchor(room, "EntryPrompt", 20, 4, 3)
	local entryPrompt =
		Build.Prompt(entryAnchor, { action = "Return to campus", object = "Revenue Office", distance = 8 })

	local tutorAnchor = Build.Anchor(room, "TutorPrompt", 33, 4, 26)
	local tutorPrompt = Build.Prompt(tutorAnchor, { action = "Ask", object = "Lecturer", enabled = false })

	local npcFolder = Instance.new("Folder")
	npcFolder.Name = "Npcs"
	npcFolder.Parent = room.model

	return {
		room = room,
		entryPrompt = entryPrompt,
		playerSpawn = Build.At(room, 20, 3, 6),
		drumPrompt = drumPrompt,
		drum = drum,
		drumLabel = drumLabel,
		filePrompt = filePrompt,
		seatPrompt = seatPrompt,
		seatSpot = CFrame.lookAt(Build.Pos(room, 20, 3, 17), Build.Pos(room, 20, 3, 30)),
		modelLabel = modelLabel,
		windows = windows,
		calendar = calendar,
		calendarTiles = tiles,
		screenLabel = screenLabel,
		tutorSpot = CFrame.lookAt(Build.Pos(room, 33, 3, 28), Build.Pos(room, 20, 3, 18)),
		tutorPrompt = tutorPrompt,
		npcFolder = npcFolder,
	}
end

return Room
