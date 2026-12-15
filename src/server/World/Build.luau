--!strict
-- Geometry helpers that place parts in GDD room coordinates (docs/GDD.md §2 "Shared world contract"):
-- origin at the room's inside lower-left corner as seen on entry, X to the right, plan depth Z "into the
-- drawing" mapped to NEGATIVE world Z, floor at Y = 0, all placements are centres. Walls are 1 thick, 16 high.

local Build = {}

Build.Colors = {
	Cream = Color3.fromRGB(246, 240, 221),
	Floor = Color3.fromRGB(236, 228, 210),
	Wall = Color3.fromRGB(250, 247, 238),
	Green = Color3.fromRGB(125, 194, 66),
	DarkGreen = Color3.fromRGB(76, 124, 44),
	Gold = Color3.fromRGB(242, 193, 78),
	Navy = Color3.fromRGB(22, 48, 74),
	Wood = Color3.fromRGB(196, 150, 98),
	Steel = Color3.fromRGB(190, 196, 202),
	Plant = Color3.fromRGB(70, 150, 70),
	White = Color3.fromRGB(255, 255, 255),
	Red = Color3.fromRGB(220, 80, 70),
}

export type Room = {
	model: Model,
	origin: CFrame,
	width: number,
	depth: number,
}

local WALL_H = 16

function Build.NewRoom(parent: Instance, name: string, origin: CFrame, width: number, depth: number): Room
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return { model = model, origin = origin, width = width, depth = depth }
end

-- World CFrame for a plan point (x, z) at height y.
function Build.At(room: Room, x: number, y: number, z: number): CFrame
	return room.origin * CFrame.new(x, y, -z)
end

function Build.Pos(room: Room, x: number, y: number, z: number): Vector3
	return Build.At(room, x, y, z).Position
end

export type PartOpts = {
	color: Color3?,
	material: Enum.Material?,
	transparency: number?,
	collide: boolean?,
	y: number?, -- bottom of the part (default 0)
	shape: Enum.PartType?,
	yaw: number?, -- degrees, rotation about Y
	parent: any, -- Instance; `any` avoids invariance errors when a Model is passed
}

-- A box centred on plan (x, z), width along X, depth along plan Z, standing on `opts.y` (default floor).
function Build.Box(
	room: Room,
	name: string,
	x: number,
	z: number,
	w: number,
	d: number,
	h: number,
	opts: PartOpts?
): Part
	local o: PartOpts = opts or {}
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = Vector3.new(w, h, d)
	p.Color = o.color or Build.Colors.Cream
	p.Material = o.material or Enum.Material.SmoothPlastic
	p.Transparency = o.transparency or 0
	p.CanCollide = if o.collide == nil then true else o.collide
	if o.shape then
		p.Shape = o.shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = Build.At(room, x, (o.y or 0) + h / 2, z) * CFrame.Angles(0, math.rad(o.yaw or 0), 0)
	p.Parent = o.parent or room.model
	return p
end

-- Decoration that players walk through (trim, floor markings).
function Build.Decal(
	room: Room,
	name: string,
	x: number,
	z: number,
	w: number,
	d: number,
	color: Color3,
	opts: PartOpts?
): Part
	local o: PartOpts = table.clone(opts or {})
	o.color = color
	o.collide = false
	o.y = o.y or 0.01
	local p = Build.Box(room, name, x, z, w, d, 0.05, o)
	p.CanQuery = false
	p.CanTouch = false
	return p
end

export type Opening = { side: string, at: number, width: number, height: number }

-- Floor, four walls with openings, and an optional ceiling.
function Build.Shell(
	room: Room,
	opts: {
		floor: Color3?,
		wall: Color3?,
		ceiling: boolean?,
		ceilingTransparency: number?,
		openings: { Opening }?,
	}
)
	local W, D = room.width, room.depth
	local wallColor = opts.wall or Build.Colors.Wall
	local shell = Instance.new("Model")
	shell.Name = "SHELL-01"
	shell.Parent = room.model
	local po: PartOpts = { parent = shell, color = wallColor }

	local floor = Build.Box(
		room,
		"Floor",
		W / 2,
		D / 2,
		W + 2,
		D + 2,
		1,
		{ parent = shell, color = opts.floor or Build.Colors.Floor, y = -1 }
	)
	floor.Material = Enum.Material.SmoothPlastic

	local openings: { Opening } = opts.openings or {}
	-- Build one wall along `side`, splitting it around its openings.
	local function wall(side: string)
		local horizontal = side == "S" or side == "N"
		local length = if horizontal then W + 2 else D
		local start = if horizontal then -1 else 0
		local cuts = {}
		for _, o in openings do
			if o.side == side then
				table.insert(cuts, o)
			end
		end
		table.sort(cuts, function(a, b)
			return a.at < b.at
		end)
		local function segment(a: number, b: number, y: number, h: number)
			if b - a <= 0.01 then
				return
			end
			local mid = (a + b) / 2
			local o = table.clone(po)
			o.y = y
			if side == "S" then
				Build.Box(room, "Wall", mid, -0.5, b - a, 1, h, o)
			elseif side == "N" then
				Build.Box(room, "Wall", mid, D + 0.5, b - a, 1, h, o)
			elseif side == "W" then
				Build.Box(room, "Wall", -0.5, mid, 1, b - a, h, o)
			else
				Build.Box(room, "Wall", W + 0.5, mid, 1, b - a, h, o)
			end
		end
		local cursor = start
		for _, c in cuts do
			segment(cursor, c.at - c.width / 2, 0, WALL_H)
			segment(c.at - c.width / 2, c.at + c.width / 2, c.height, WALL_H - c.height) -- lintel
			cursor = c.at + c.width / 2
		end
		segment(cursor, start + length, 0, WALL_H)
	end
	for _, side in { "S", "N", "W", "E" } do
		wall(side)
	end

	-- Green skirting along the inside of the walls.
	local skirt: PartOpts = { parent = shell, color = Build.Colors.Green, collide = false }
	Build.Box(room, "Skirting", W / 2, 0.1, W, 0.2, 1, skirt)
	Build.Box(room, "Skirting", W / 2, D - 0.1, W, 0.2, 1, skirt)
	Build.Box(room, "Skirting", 0.1, D / 2, 0.2, D, 1, skirt)
	Build.Box(room, "Skirting", W - 0.1, D / 2, 0.2, D, 1, skirt)

	if opts.ceiling then
		local ceil = Build.Box(room, "Ceiling", W / 2, D / 2, W + 2, D + 2, 1, {
			parent = shell,
			color = Build.Colors.White,
			y = WALL_H,
			transparency = opts.ceilingTransparency,
			material = if opts.ceilingTransparency then Enum.Material.Glass else Enum.Material.SmoothPlastic,
		})
		ceil.CastShadow = false
		-- Light strips
		local rows = math.max(1, math.floor(D / 16))
		for i = 1, rows do
			local z = D * i / (rows + 1)
			local strip = Build.Box(room, "LightStrip", W / 2, z, W * 0.7, 1, 0.2, {
				parent = shell,
				color = Color3.fromRGB(255, 248, 225),
				material = Enum.Material.Neon,
				y = WALL_H - 0.2,
				collide = false,
			})
			local light = Instance.new("SurfaceLight")
			light.Face = Enum.NormalId.Bottom
			light.Brightness = 1.2
			light.Range = 22
			light.Angle = 120
			light.Color = Color3.fromRGB(255, 244, 220)
			light.Parent = strip
		end
	end
	return shell
end

export type TextOpts = {
	face: Enum.NormalId?,
	color: Color3?,
	bg: Color3?,
	bgTransparency: number?,
	font: Enum.Font?,
	ppu: number?, -- pixels per stud
	align: Enum.TextXAlignment?,
	wrap: boolean?,
	scaled: boolean?,
	size: number?,
	padding: number?,
}

-- Puts text on a part face. Returns the TextLabel so callers can update it.
function Build.Text(part: BasePart, text: string, opts: TextOpts?): TextLabel
	local o: TextOpts = opts or {}
	local gui = Instance.new("SurfaceGui")
	gui.Face = o.face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = o.ppu or 40
	gui.LightInfluence = 0.2
	gui.MaxDistance = 140
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = o.bg or Build.Colors.Navy
	label.BackgroundTransparency = o.bgTransparency or (if o.bg then 0 else 1)
	label.TextColor3 = o.color or Build.Colors.Navy
	label.Font = o.font or Enum.Font.GothamBold
	label.TextWrapped = if o.wrap == nil then true else o.wrap
	label.TextScaled = if o.scaled == nil then true else o.scaled
	if o.size then
		label.TextSize = o.size
	end
	label.TextXAlignment = o.align or Enum.TextXAlignment.Center
	label.RichText = true
	label.Text = text
	local pad = Instance.new("UIPadding")
	local px = UDim.new(0, o.padding or 12)
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = px, px, px, px
	pad.Parent = label
	label.Parent = gui
	return label
end

-- A floating label above a part (always faces the camera).
function Build.Billboard(adornee: BasePart, text: string, offsetY: number, size: Vector2?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale((size or Vector2.new(8, 1.5)).X, (size or Vector2.new(8, 1.5)).Y)
	gui.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = 80
	gui.AlwaysOnTop = false
	gui.Parent = adornee
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Build.Colors.Navy
	label.TextStrokeColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	return label
end

export type PromptOpts = {
	action: string,
	object: string?,
	hold: number?,
	distance: number?,
	enabled: boolean?,
	key: Enum.KeyCode?,
}

-- ProximityPrompt per GDD §2: 6 studs, line of sight, E / tap / gamepad X.
function Build.Prompt(parent: Instance, o: PromptOpts): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.ActionText = o.action
	p.ObjectText = o.object or ""
	p.HoldDuration = o.hold or 0
	p.MaxActivationDistance = o.distance or 6
	p.RequiresLineOfSight = false
	p.KeyboardKeyCode = o.key or Enum.KeyCode.E
	p.GamepadKeyCode = Enum.KeyCode.ButtonX
	p.Enabled = if o.enabled == nil then true else o.enabled
	p.Parent = parent
	return p
end

-- An invisible anchor part to hang prompts/labels on.
function Build.Anchor(room: Room, name: string, x: number, y: number, z: number, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.5, 0.5, 0.5)
	p.CFrame = Build.At(room, x, y, z)
	p.Parent = parent or room.model
	return p
end

-- A potted plant made of parts.
function Build.Plant(room: Room, x: number, z: number, scale: number?, parent: Instance?)
	local s = scale or 1
	local m = Instance.new("Model")
	m.Name = "Plant"
	m.Parent = parent or room.model
	Build.Box(room, "Pot", x, z, 2 * s, 2 * s, 1.6 * s, { parent = m, color = Build.Colors.Gold })
	Build.Box(room, "Leaves", x, z, 3 * s, 3 * s, 3 * s, {
		parent = m,
		color = Build.Colors.Plant,
		shape = Enum.PartType.Ball,
		y = 1.4 * s,
		material = Enum.Material.Grass,
	})
	return m
end

return Build
