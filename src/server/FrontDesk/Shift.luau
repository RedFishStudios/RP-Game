--!strict
-- One Front Desk shift in one room copy (docs/GDD.md §5). The server owns the clock, the queue, every
-- random roll, the answers and the result. Clients only trigger prompts and pick an option by index.
--
-- Flow: guests walk in from the west door and queue on the dots → the desk owner rings the bell → the
-- oldest guest walks to the counter (patience starts on arrival; the day clock starts with the first arrival)
-- → the glowing station for that request opens a choice panel → answer → guest leaves east, next guest can be
-- called. Day ends at the clock (75 / 67 / 59 s) → score sheet → next day; after day 3 or at 0 satisfaction
-- → final report and Gold.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Content = require(ReplicatedStorage.Shared.Content.FrontDesk)
local Net = require(ReplicatedStorage.Shared.Net)
local Rules = require(ReplicatedStorage.Shared.FrontDeskRules)
local FrontDeskRoom = require(script.Parent.Parent.World.FrontDeskRoom)
local Npc = require(script.Parent.Parent.Npc)

type Refs = FrontDeskRoom.FrontDeskRefs

local Shift = {}
Shift.__index = Shift

local TICK = 0.1
local DAY_SHEET_TIMEOUT = 15

type GuestRec = {
	id: number,
	guest: Rules.Guest,
	model: Model?,
	state: "queued" | "toDesk" | "atDesk" | "leaving",
	desk: string?,
	arrivedAt: number?,
	token: string?,
	prop: BasePart?,
	label: TextLabel?,
	bubble: TextLabel?,
	remaining: number?, -- patience left when requeued from a closed desk
	patienceNow: number?, -- patience for the current visit to the counter
}

export type Hooks = {
	settle: (player: Player, amount: number, receipt: string, teamSize: number, points: number) -> any,
	release: (shift: any) -> (),
}

local toastEv = Net.Event("Toast")
local openPanelEv = Net.Event("OpenPanel")
local closePanelEv = Net.Event("ClosePanel")
local daySheetEv = Net.Event("DaySheet")
local finalEv = Net.Event("FinalReport")

local function now(): number
	return os.clock()
end

function Shift.new(refs: Refs, players: { Player }, hooks: Hooks)
	local self = setmetatable({}, Shift)
	self.refs = refs
	self.players = table.clone(players)
	self.teamSize = #players -- records are kept per starting team size
	self.worked = {} :: { [Player]: boolean } -- GDD §2: only players with a validated work action are paid
	self.hooks = hooks
	self.rng = Random.new()
	self.alive = true
	self.receipt = HttpService:GenerateGUID(false)
	self.phase = "Running" :: string -- Running | DaySheet | Final | Closed
	self.day = 1
	self.sat = 100
	self.totals = { pts = 0, best = 0, served = 0, handleTimes = {} :: { number } }
	self.nextId = 0
	self.queue = {} :: { GuestRec } -- waiting guests, oldest first
	self.active = {} :: { [string]: GuestRec } -- desk letter -> guest walking to / standing at it
	self.connections = {} :: { RBXScriptConnection }
	self.acks = {} :: { [Player]: boolean }
	self.firstCall = true
	self.firstArrival = true

	-- Desks: centre first, then A and C (GDD §5). One desk per player.
	self.deskOwner = {} :: { [string]: Player }
	self.openDesks = {} :: { string }
	for i, player in players do
		local letter = refs.deskOrder[i]
		if letter then
			self.deskOwner[letter] = player
			table.insert(self.openDesks, letter)
		end
	end
	for letter, desk in refs.desks do
		local open = if self.deskOwner[letter] then true else false
		desk.closedSign.Transparency = if open then 1 else 0
		for _, gui in desk.closedSign:GetChildren() do
			if gui:IsA("SurfaceGui") then
				gui.Enabled = not open
			end
		end
		for name, s in desk.stations do
			table.insert(
				self.connections,
				s.prompt.Triggered:Connect(function(player)
					self:onStation(player, letter, name)
				end)
			)
		end
	end

	self:startDay()
	for letter, player in self.deskOwner do
		toastEv:FireClient(
			player,
			`You're on Desk {letter}. Walk behind it and ring the 🛎️ bell to call your first guest.`,
			""
		)
	end
	task.spawn(function()
		while self.alive do
			task.wait(TICK)
			if self.alive then
				self:tick()
			end
		end
	end)
	return self
end

-- ── helpers ──────────────────────────────────────────────────────────────

function Shift.toastAll(self: any, text: string, kind: string)
	for _, p in self.players do
		toastEv:FireClient(p, text, kind)
	end
end

function Shift.setStation(self: any, letter: string, name: string, enabled: boolean, action: string?)
	local desk = self.refs.desks[letter]
	local s = desk.stations[name]
	s.prompt.Enabled = enabled
	if action then
		s.prompt.ActionText = action
	end
	desk.glow[name].Enabled = enabled and name ~= "Bell"
end

function Shift.refreshDesk(self: any, letter: string)
	local rec = self.active[letter]
	local running = self.phase == "Running"
	local canCall = running and rec == nil
	self:setStation(
		letter,
		"Bell",
		canCall,
		if #self.queue > 0 then "Call next guest" else "Call next guest (queue empty)"
	)
	for _, name in { "KeyRack", "Folio", "Phone", "Guest" } do
		local wanted = running and rec ~= nil and rec.state == "atDesk" and Rules.StationFor[rec.guest.kind] == name
		self:setStation(letter, name, wanted)
	end
end

function Shift.refreshAllDesks(self: any)
	for _, letter in self.openDesks do
		self:refreshDesk(letter)
	end
end

local function guestBillboard(model: Model, name: string, tag: string): (TextLabel, TextLabel)
	local head = model:FindFirstChild("Head") :: BasePart
	local gui = Instance.new("BillboardGui")
	gui.Name = "GuestInfo"
	gui.Size = UDim2.fromOffset(260, 150)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
	gui.MaxDistance = 70
	gui.Parent = head

	local bubble = Instance.new("TextLabel")
	bubble.Name = "Request"
	bubble.Size = UDim2.new(1, 0, 0, 84)
	bubble.BackgroundColor3 = Color3.fromRGB(246, 240, 221)
	bubble.TextColor3 = Color3.fromRGB(38, 51, 42)
	bubble.Font = Enum.Font.GothamMedium
	bubble.TextScaled = true
	bubble.TextWrapped = true
	bubble.Visible = false
	bubble.Text = ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = bubble
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom =
		UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = bubble
	bubble.Parent = gui

	local label = Instance.new("TextLabel")
	label.Name = "Name"
	label.Position = UDim2.fromOffset(0, 90)
	label.Size = UDim2.new(1, 0, 0, 28)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(22, 48, 74)
	label.TextStrokeColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = `{name} · {tag}`
	label.Parent = gui

	-- Patience bar; the client animates Fill from the PatienceStart / PatienceTotal attributes.
	local bar = Instance.new("Frame")
	bar.Name = "Patience"
	bar.Position = UDim2.new(0.15, 0, 0, 124)
	bar.Size = UDim2.new(0.7, 0, 0, 12)
	bar.BackgroundColor3 = Color3.fromRGB(221, 211, 180)
	bar.BorderSizePixel = 0
	bar.Visible = false
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(121, 185, 68)
	fill.BorderSizePixel = 0
	fill.Parent = bar
	local c2 = Instance.new("UICorner")
	c2.CornerRadius = UDim.new(1, 0)
	c2.Parent = bar
	bar.Parent = gui
	return label, bubble
end

function Shift.spawnGuest(self: any, forceKind: Rules.Kind?)
	if #self.queue + self:activeCount() >= Rules.MaxGuests(#self.openDesks) then
		return
	end
	self.nextId += 1
	local guest = Rules.MakeGuest(self.rng, self.day, self.deck, forceKind)
	local rec: GuestRec = { id = self.nextId, guest = guest, state = "queued" }
	local look = Content.GuestLooks[guest.kind]
	local door = self.refs.guestDoor
	local model = Npc.Spawn({
		name = `Guest{rec.id}`,
		look = { shirt = look.shirt, pants = look.pants, prop = look.prop },
		cframe = CFrame.lookAt(door, door + Vector3.new(1, 0, 0)),
		parent = self.refs.guestFolder,
	})
	model:SetAttribute("GuestId", rec.id)
	rec.model = model
	rec.label, rec.bubble =
		guestBillboard(model, guest.name, if guest.kind == "recovery" then "…something's happening" else guest.tag)
	table.insert(self.queue, rec)
	self:reflowQueue()
end

function Shift.activeCount(self: any): number
	local n = 0
	for _ in self.active do
		n += 1
	end
	return n
end

-- Walk every queued guest to its dot (head first).
function Shift.reflowQueue(self: any)
	for i, rec in self.queue do
		local spot = self.refs.queueSpots[math.min(i, #self.refs.queueSpots)]
		local model = rec.model
		if model then
			task.spawn(function()
				if Npc.Walk(model, { spot }) and rec.state == "queued" then
					Npc.Face(model, spot + Vector3.new(0, 0, -1))
				end
			end)
		end
	end
	self:refreshAllDesks()
end

-- Keep at least one waiting guest per staffed desk (GDD §5 refill rule).
function Shift.refill(self: any)
	while #self.queue < #self.openDesks and #self.queue + self:activeCount() < Rules.MaxGuests(#self.openDesks) do
		self:spawnGuest()
	end
end

function Shift.removeGuest(self: any, rec: GuestRec, mood: string?)
	rec.state = "leaving"
	if rec.prop then
		rec.prop:Destroy()
		rec.prop = nil
	end
	local model = rec.model
	if not model then
		return
	end
	model:SetAttribute("PatienceTotal", nil)
	if rec.bubble then
		rec.bubble.Visible = mood ~= nil
		rec.bubble.Text = mood or ""
	end
	local head = model:FindFirstChild("Head")
	local info = head and head:FindFirstChild("GuestInfo")
	local bar = info and info:FindFirstChild("Patience")
	if bar then
		(bar :: Frame).Visible = false
	end
	local pivot = model:GetPivot().Position
	local path = { Vector3.new(pivot.X, pivot.Y, self.refs.exitPoint.Z), self.refs.exitPoint }
	task.spawn(function()
		Npc.Walk(model, path)
		model:Destroy()
	end)
end

function Shift.showProp(self: any, rec: GuestRec, letter: string)
	local case = rec.guest.case
	if not case then
		return
	end
	local desk = self.refs.desks[letter]
	local p = Instance.new("Part")
	p.Name = case.id
	p.Anchored = true
	p.CanCollide = false
	p.Size = Vector3.new(2.5, 2.5, 2.5)
	p.Shape = Enum.PartType.Ball
	p.Color = Color3.fromRGB(242, 193, 78)
	p.Material = Enum.Material.SmoothPlastic
	p.CFrame = desk.propSpot * CFrame.new(0, 1.6, 0)
	p.Parent = self.refs.propFolder
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 90)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 80
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.fromRGB(22, 48, 74)
	t.TextStrokeColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Text = `{case.emo}\n{case.tag} · Desk {letter}`
	t.Parent = gui
	rec.prop = p
end

-- ── player actions ───────────────────────────────────────────────────────

function Shift.deskOf(self: any, player: Player): string?
	for letter, owner in self.deskOwner do
		if owner == player then
			return letter
		end
	end
	return nil
end

function Shift.onStation(self: any, player: Player, letter: string, name: string)
	if self.phase ~= "Running" then
		return
	end
	if self.deskOwner[letter] ~= player then
		local mine = self:deskOf(player)
		if mine then
			toastEv:FireClient(player, `That's Desk {letter}. Yours is Desk {mine}.`, "")
		end
		return
	end
	local rec = self.active[letter]
	if name == "Bell" then
		if rec == nil then
			self.worked[player] = true
			self:callNext(letter)
		end
		return
	end
	if not rec or rec.state ~= "atDesk" or Rules.StationFor[rec.guest.kind] ~= name then
		return
	end
	rec.token = HttpService:GenerateGUID(false)
	local options = {}
	for _, c in rec.guest.choices do
		table.insert(options, c.text)
	end
	local titles =
		{ KeyRack = "🔑 Key rack", Folio = "🧾 Guest folio", Phone = "☎️ Desk phone", Guest = "💬 Respond" }
	local subtitles = {
		KeyRack = "Hand over the key that matches EVERY detail of the booking.",
		Folio = "Present the correct total: nights × rate + extras.",
		Phone = "Put the request through to the right department.",
		Guest = "Choose what you say.",
	}
	openPanelEv:FireClient(player, {
		token = rec.token,
		title = titles[name],
		subtitle = subtitles[name],
		who = `{rec.guest.name} · {rec.guest.tag}`,
		prompt = rec.guest.request,
		options = options,
	})
end

function Shift.callNext(self: any, letter: string)
	local rec = table.remove(self.queue, 1)
	if not rec then
		self:toastAll("Lobby is quiet. Breathe.", "")
		self:refill()
		return
	end
	rec.state = "toDesk"
	rec.desk = letter
	self.active[letter] = rec
	self:reflowQueue()
	self:refill()
	local desk = self.refs.desks[letter]
	local model = rec.model :: Model
	task.spawn(function()
		local spot = desk.guestSpot.Position
		local ok = Npc.Walk(model, { spot })
		if not ok or not self.alive or self.active[letter] ~= rec or self.phase ~= "Running" then
			return
		end
		model:PivotTo(desk.guestSpot)
		self:arrive(rec, letter)
	end)
end

function Shift.arrive(self: any, rec: GuestRec, letter: string)
	rec.state = "atDesk"
	rec.arrivedAt = now()
	if not self.dayEndsAt then
		self.dayEndsAt = now() + Rules.DayLength[self.day]
	end
	local model = rec.model :: Model
	model:SetAttribute("PatienceStart", workspace:GetServerTimeNow())
	-- A guest requeued from a closed desk keeps only the patience it had left.
	local patience = rec.remaining or rec.guest.patience
	rec.remaining = nil
	rec.patienceNow = patience
	model:SetAttribute("PatienceTotal", patience)
	local head = model:FindFirstChild("Head")
	local info = head and head:FindFirstChild("GuestInfo")
	local bar = info and info:FindFirstChild("Patience")
	if bar then
		(bar :: Frame).Visible = true
	end
	if rec.bubble then
		rec.bubble.Text = rec.guest.request
		rec.bubble.Visible = true
	end
	if rec.label and rec.guest.kind == "recovery" then
		rec.label.Text = `{rec.guest.name} · {rec.guest.tag}`
	end
	self:showProp(rec, letter)
	self:refreshDesk(letter)
	if self.firstArrival then
		self.firstArrival = false
		local station = ({ KeyRack = "KEY RACK", Folio = "FOLIO", Phone = "PHONE", Guest = "guest" })[Rules.StationFor[rec.guest.kind]]
		self:toastAll(`Read the request, then use the glowing {station} on your desk.`, "")
	end
end

function Shift.choose(self: any, player: Player, token: string, index: number)
	if self.phase ~= "Running" or typeof(token) ~= "string" or typeof(index) ~= "number" then
		return
	end
	for letter, rec in self.active do
		if rec.token == token and rec.state == "atDesk" and self.deskOwner[letter] == player then
			local choice = rec.guest.choices[math.floor(index)]
			if choice then
				self.worked[player] = true
				self:resolve(letter, rec, choice.grade, choice.why, false)
			end
			return
		end
	end
end

-- grade "bad" with timedOut = true is a walkout.
function Shift.resolve(self: any, letter: string, rec: GuestRec, grade: Rules.Grade, why: string?, timedOut: boolean)
	local key = if timedOut then "timeout" else grade
	local pts = Rules.Points[key]
	self.sat = math.clamp(self.sat + Rules.Satisfaction[key], 0, 100)
	local d = self.dayStats
	d.pts += pts
	d.served += 1
	if grade == "best" and not timedOut then
		d.best += 1
	end
	local handle = if timedOut then (rec.patienceNow or rec.guest.patience) else now() - (rec.arrivedAt or now())
	table.insert(d.handleTimes, handle)

	if (timedOut or grade ~= "best") and not d.missed then
		local better
		for _, c in rec.guest.choices do
			if c.grade == "best" then
				better = c.text
			end
		end
		d.missed = {
			tag = rec.guest.tag,
			better = better,
			why = if timedOut then "The guest gave up waiting. Read, act, then call the next guest." else why,
		}
	end

	local owner = self.deskOwner[letter]
	if owner then
		closePanelEv:FireClient(owner)
		if timedOut then
			toastEv:FireClient(owner, "😤 The guest stormed off. −13 satisfaction.", "bad")
		elseif grade == "best" then
			toastEv:FireClient(owner, if why then `✓ +{pts}  {why}` else `✓ +{pts}  Spot on.`, "good")
		elseif grade == "ok" then
			toastEv:FireClient(owner, `… +{pts}  {why or ""}`, "")
		else
			toastEv:FireClient(owner, `✗ +{pts}  {why or ""}`, "bad")
		end
	end

	self.active[letter] = nil
	local mood = if timedOut
		then "That's it, I'm leaving! 😤"
		elseif grade == "best" then "Thank you! 😊"
		elseif grade == "ok" then "Hmm… okay."
		else "Unbelievable. 😠"
	self:removeGuest(rec, mood)

	if timedOut or self.rng:NextNumber() < Rules.ReplaceChance then
		self:spawnGuest()
	end
	self:refill()
	self:refreshDesk(letter)

	if self.sat <= 0 then
		self:endDay(true)
	end
end

-- ── clock ────────────────────────────────────────────────────────────────

function Shift.tick(self: any)
	if self.phase ~= "Running" then
		return
	end
	local t = now()
	for letter, rec in self.active do
		if rec.state == "atDesk" and rec.arrivedAt and t - rec.arrivedAt >= (rec.patienceNow or rec.guest.patience) then
			self:resolve(letter, rec, "bad", nil, true)
			if self.phase ~= "Running" then
				return
			end
		end
	end
	local remaining = if self.dayEndsAt then math.max(0, self.dayEndsAt - t) else Rules.DayLength[self.day]
	local secs = math.ceil(remaining)
	local label = if self.teamSize > 1 then "TEAM SATISFACTION" else "SATISFACTION"
	local text =
		string.format("DAY %d / 3   ·   %d:%02d   ·   %s %d%%", self.day, secs // 60, secs % 60, label, self.sat)
	if self.refs.boardLabel.Text ~= text then
		self.refs.boardLabel.Text = text
	end
	if self.dayEndsAt and t >= self.dayEndsAt then
		self:endDay(false)
	end
end

function Shift.clearGuests(self: any)
	for letter, rec in self.active do
		self.active[letter] = nil
		self:removeGuest(rec, nil)
	end
	for _, rec in self.queue do
		self:removeGuest(rec, nil)
	end
	self.queue = {}
end

function Shift.startDay(self: any)
	self.deck = Rules.NewCaseDeck(self.rng)
	self.dayStats = { pts = 0, served = 0, best = 0, handleTimes = {}, missed = nil }
	self.dayEndsAt = nil
	self.phase = "Running"
	for i = 1, Rules.InitialGuests(#self.openDesks) do
		-- Tutorial: the very first guest of the shift is always a check-in.
		self:spawnGuest(if self.day == 1 and i == 1 then "checkin" else nil)
	end
	self:refreshAllDesks()
end

function Shift.endDay(self: any, revolt: boolean)
	if self.phase ~= "Running" then
		return
	end
	self.phase = "DaySheet"
	for _, p in self.players do
		closePanelEv:FireClient(p)
	end
	self:clearGuests()
	self:refreshAllDesks()

	local d = self.dayStats
	local t = self.totals
	t.pts += d.pts
	t.best += d.best
	t.served += d.served
	for _, h in d.handleTimes do
		table.insert(t.handleTimes, h)
	end

	if revolt then
		self:final(true)
		return
	end

	local sheet =
		Rules.DaySheet({ served = d.served, best = d.best, handleTimes = d.handleTimes, satisfaction = self.sat })
	local reviews = if sheet.goodDay
		then {
			Content.Reviews.good[self.rng:NextInteger(1, #Content.Reviews.good)],
			Content.Reviews.neutral[self.rng:NextInteger(1, #Content.Reviews.neutral)],
		}
		else {
			Content.Reviews.poor[self.rng:NextInteger(1, #Content.Reviews.poor)],
			Content.Reviews.neutral[self.rng:NextInteger(1, #Content.Reviews.neutral)],
		}
	local improvement = if d.missed
		then `{d.missed.tag}: {d.missed.why or ""}{if d.missed.better
			then `\nBetter answer: "{d.missed.better}"`
			else ""}`
		else "Clean day — every guest got the right answer."
	local lastDay = self.day >= Rules.Days
	local payload = {
		day = self.day,
		served = d.served,
		points = d.pts,
		satisfaction = self.sat,
		satGrade = sheet.satGrade,
		serviceGrade = sheet.serviceGrade,
		speedGrade = sheet.speedGrade,
		servicePct = sheet.servicePct,
		avgSeconds = sheet.avgSeconds,
		goodDay = sheet.goodDay,
		reviews = reviews,
		improvement = improvement,
		lastDay = lastDay,
	}
	self.acks = {}
	for _, p in self.players do
		daySheetEv:FireClient(p, payload)
	end
	local day = self.day
	task.delay(DAY_SHEET_TIMEOUT, function()
		if self.alive and (self.phase :: string) == "DaySheet" and self.day == day then
			self:advanceDay()
		end
	end)
end

function Shift.ack(self: any, player: Player)
	if self.phase ~= "DaySheet" then
		return
	end
	self.acks[player] = true
	self:checkAcks()
end

function Shift.checkAcks(self: any)
	for _, p in self.players do
		if not self.acks[p] then
			return
		end
	end
	self:advanceDay()
end

function Shift.advanceDay(self: any)
	if self.phase ~= "DaySheet" then
		return
	end
	if self.day >= Rules.Days then
		self:final(false)
		return
	end
	self.day += 1
	self.sat = math.min(100, self.sat + Rules.DayRecovery)
	self:startDay()
	self:toastAll(`Day {self.day}: guests are less patient today. Ring the bell when you're ready.`, "")
end

function Shift.final(self: any, revolt: boolean)
	self.phase = "Final"
	self:refreshAllDesks()
	local t = self.totals
	local avg = 0
	if #t.handleTimes > 0 then
		local sum = 0
		for _, h in t.handleTimes do
			sum += h
		end
		avg = sum / #t.handleTimes
	end
	local payout = Rules.Payout(t.pts, self.sat)
	for _, p in self.players do
		-- Observers who never rang a bell or answered a guest are not paid (GDD §2).
		local settlement = if self.worked[p]
			then self.hooks.settle(p, payout, self.receipt, self.teamSize, t.pts)
			else { amount = 0, slam = 0, balance = p:GetAttribute("Gold") or 0, best = false }
		finalEv:FireClient(p, {
			observed = not self.worked[p],
			best = settlement.best,
			teamSize = self.teamSize,
			revolt = revolt,
			served = t.served,
			perfect = t.best,
			avgSeconds = avg,
			points = t.pts,
			satisfaction = self.sat,
			gold = settlement.amount,
			slam = settlement.slam,
			balance = settlement.balance,
			lesson = Content.Lesson,
			module = "H202 + H307",
		})
	end
	self.refs.boardLabel.Text = if revolt then "THE LOBBY REVOLTED" else "SHIFT COMPLETE — THANK YOU!"
end

-- A player left (door or disconnect). Their desk closes; a guest at it goes back to the head of the queue with
-- the patience it had left, and later load is planned for the desks that remain (GDD §2).
function Shift.removePlayer(self: any, player: Player)
	local i = table.find(self.players, player)
	if not i then
		return
	end
	table.remove(self.players, i)
	self.acks[player] = nil
	if player.Parent then
		closePanelEv:FireClient(player)
	end
	local letter = self:deskOf(player)
	if not letter then
		return
	end
	self.deskOwner[letter] = nil
	table.remove(self.openDesks, table.find(self.openDesks, letter) :: number)
	local desk = self.refs.desks[letter]
	desk.closedSign.Transparency = 0
	for _, gui in desk.closedSign:GetChildren() do
		if gui:IsA("SurfaceGui") then
			gui.Enabled = true
		end
	end
	for name in desk.stations do
		self:setStation(letter, name, false)
	end
	local rec = self.active[letter]
	if rec and self.alive then
		self.active[letter] = nil
		if rec.state == "atDesk" and rec.arrivedAt then
			rec.remaining = math.max(3, (rec.patienceNow or rec.guest.patience) - (now() - rec.arrivedAt))
		end
		rec.state = "queued"
		rec.desk = nil
		rec.arrivedAt = nil
		if rec.prop then
			rec.prop:Destroy()
			rec.prop = nil
		end
		if rec.model then
			rec.model:SetAttribute("PatienceTotal", nil)
		end
		if rec.bubble then
			rec.bubble.Visible = false
		end
		table.insert(self.queue, 1, rec)
		self:reflowQueue()
	end
	if #self.players > 0 then
		self:toastAll(
			`{player.DisplayName} left — Desk {letter} is closed. The queue is now shared by your desks.`,
			""
		)
		if self.phase == "DaySheet" then
			self:checkAcks()
		end
	end
end

-- Ends the shift and frees the room. No reward unless final() already ran.
function Shift.close(self: any)
	if not self.alive then
		return
	end
	self.alive = false
	self.phase = "Closed"
	for _, c in self.connections do
		c:Disconnect()
	end
	for _, p in self.players do
		if p.Parent then
			closePanelEv:FireClient(p)
		end
	end
	self:clearGuests()
	for _, prop in self.refs.propFolder:GetChildren() do
		prop:Destroy()
	end
	for letter, desk in self.refs.desks do
		for name in desk.stations do
			self:setStation(letter, name, false)
		end
		desk.closedSign.Transparency = 0
		for _, gui in desk.closedSign:GetChildren() do
			if gui:IsA("SurfaceGui") then
				gui.Enabled = true
			end
		end
	end
	self.refs.boardLabel.Text = "FRONT DESK · H202 + H307"
end

return Shift
