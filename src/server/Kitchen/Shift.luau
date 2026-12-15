--!strict
-- One service at The Pass · H308 (docs/GDD.md §4). Server-authoritative: players only trigger prompts.
-- Tickets hang above seven plates on the pass; each station has two shared slots; the shelf has eight spots.
-- State is mirrored onto parts as attributes (Food, State, Items, Plated) so clients and tests can read it.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(script.Parent.Parent.World.Build)
local Content = require(ReplicatedStorage.Shared.Content.Kitchen)
local KitchenRoom = require(script.Parent.Parent.World.KitchenRoom)
local Net = require(ReplicatedStorage.Shared.Net)
local Npc = require(script.Parent.Parent.Npc)
local Rules = require(ReplicatedStorage.Shared.KitchenRules)

local toastEv = Net.Event("Toast")
local sayEv = Net.Event("Say")
local finalEv = Net.Event("FinalReport")

local C = Build.Colors
local RING = {
	idle = Color3.fromRGB(150, 150, 150),
	cooking = Color3.fromRGB(255, 150, 40),
	ready = Color3.fromRGB(70, 200, 90),
	burnt = Color3.fromRGB(30, 30, 30),
}

export type Hooks = {
	settle: (player: Player, amount: number, receipt: string, teamSize: number, score: number) -> any,
	release: (shift: any) -> (),
}

type Cooking = { food: string, start: number, burnt: boolean, visual: BasePart }
type Held = { food: string, cooked: boolean, visual: BasePart? }
type Ticket = {
	n: number,
	spot: number,
	items: { string },
	plated: { [string]: boolean },
	dish: string,
	who: string,
	vip: Content.Vip?,
	total: number,
	start: number,
	npc: Model?,
	visuals: { BasePart },
}

local Shift = {}
Shift.__index = Shift

local function now(): number
	return workspace:GetServerTimeNow()
end

local function food(id: string): Content.Food
	return Content.Food(id)
end

local function itemPart(f: Content.Food, size: number): Part
	local p = Instance.new("Part")
	p.Name = f.id
	p.Size = Vector3.new(size, size * 0.45, size)
	p.Color = f.color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p:SetAttribute("Food", f.id)
	return p
end

function Shift.new(refs: KitchenRoom.KitchenRefs, players: { Player }, hooks: Hooks)
	local self = setmetatable({}, Shift) :: any
	self.refs = refs
	self.players = table.clone(players)
	self.teamSize = #players
	self.hooks = hooks
	self.worked = {} :: { [Player]: boolean }
	self.receipt = "Kitchen-" .. HttpService:GenerateGUID(false)
	self.phase = "Service"
	self.closed = false
	self.score = 0
	self.streak = 0
	self.bestStreak = 0
	self.served = 0
	self.vipServed = 0
	self.walkouts = 0
	self.wasted = 0
	self.burnt = 0
	self.vipWalked = nil :: Content.Vip?
	self.tickets = {} :: { Ticket }
	self.serial = 0
	self.attempts = 0
	self.nextSpawn = 0
	self.held = {} :: { [Player]: Held }
	self.slots = {} :: { [string]: { Cooking? } }
	self.shelf = {} :: { [number]: { food: string, visual: BasePart }? }
	self.lineIndex = {} :: { [string]: number }
	self.t0 = now() + 3 -- a short "stations ready" beat before the first ticket prints

	for name in refs.stations do
		self.slots[name] = { nil, nil }
	end
	-- Two distinct VIPs per service.
	local pool = table.clone(Content.Vips)
	self.vips = {}
	for _ = 1, #Rules.VIP_TIMES do
		table.insert(self.vips, table.remove(pool, math.random(1, #pool)))
	end
	self.vipAnnounced = {} :: { [number]: boolean }
	self.vipSpawned = {} :: { [number]: boolean }

	self:setPromptsEnabled(true)
	for _, spot in refs.pass do
		spot.paper.Transparency = 1
		spot.plate.Transparency = 1
	end

	self.chef = Npc.Spawn({
		name = "KIT-CHEF-01",
		look = { shirt = C.White, pants = Color3.fromRGB(30, 30, 36), hat = C.White, tallHat = true },
		cframe = refs.chefSpot,
		parent = refs.npcFolder,
		walkSpeed = 6,
	})
	task.spawn(function()
		local i = 1
		while not self.closed and self.chef.Parent do
			i = 3 - i
			Npc.Walk(self.chef, { refs.chefPath[i] })
			if self.closed then
				break
			end
			Npc.Face(self.chef, refs.chefPath[1] + Vector3.new(0, 0, 20))
			task.wait(2.5)
		end
	end)
	task.delay(0.8, function()
		self:chefSays(Content.ChefIntro)
		self:toastAll("Clocked in. Read the tickets on the pass, take ingredients from the bins and cook!", "")
	end)

	task.spawn(function()
		while not self.closed and self.phase == "Service" do
			self:tick()
			task.wait(0.1)
		end
	end)
	return self
end

-- Messaging ------------------------------------------------------------------------------------------------------

function Shift.toastAll(self: any, text: string, kind: string?)
	for _, p in self.players do
		toastEv:FireClient(p, text, kind)
	end
end

function Shift.toast(_self: any, player: Player, text: string, kind: string?)
	toastEv:FireClient(player, text, kind)
end

function Shift.chefSays(self: any, line: string)
	local head = self.chef and self.chef:FindFirstChild("Head")
	for _, p in self.players do
		if head then
			sayEv:FireClient(p, head, line)
		end
		-- Caption every call (GDD §9).
		toastEv:FireClient(p, `👨‍🍳 "{line}"`, "")
	end
end

function Shift.chefLine(self: any, kind: string)
	local lines = (Content.ChefLines :: any)[kind] :: { string }
	local i = (self.lineIndex[kind] or 0) % #lines + 1
	self.lineIndex[kind] = i
	self:chefSays(lines[i])
end

function Shift.setJobLine(_self: any, player: Player, held: Held?)
	if held then
		local f = food(held.food)
		player:SetAttribute("JobLine", `✋ {f.icon} {f.name}{if held.cooked then " · cooked" else " · raw"}`)
	else
		player:SetAttribute("JobLine", "✋ Hands free")
	end
end

-- Held items ---------------------------------------------------------------------------------------------------

function Shift.setHeld(self: any, player: Player, held: Held?)
	local old = self.held[player]
	if old and old.visual then
		old.visual:Destroy()
	end
	self.held[player] = held
	if held then
		local character = player.Character
		local hand = character
			and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
		if hand then
			local part = itemPart(food(held.food), 0.9)
			if not held.cooked then
				part.Transparency = 0.25
			end
			part.CFrame = hand.CFrame * CFrame.new(0, -0.6, -0.5)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hand
			weld.Part1 = part
			weld.Parent = part
			part.Name = "HeldFood"
			part.Parent = character
			held.visual = part
		end
	end
	self:setJobLine(player, held)
end

-- Stations ------------------------------------------------------------------------------------------------------

local function slotState(c: Cooking?, t: number): string
	if not c then
		return "idle"
	end
	local f = food(c.food)
	local age = t - c.start
	if age < f.cook then
		return "cooking"
	elseif age < f.cook + f.window then
		return "ready"
	end
	return "burnt"
end

function Shift.takeFromBin(self: any, player: Player, station: string, foodId: string)
	if self.phase ~= "Service" then
		return
	end
	if self.held[player] then
		self:toast(player, "Your hands are full. Cook it, plate it or leave it on the shelf.", "bad")
		return
	end
	local slots = self.slots[station]
	if slots[1] and slots[2] then
		self:chefLine("full")
		return
	end
	self.worked[player] = true
	self:setHeld(player, { food = foodId, cooked = false })
end

function Shift.useSlot(self: any, player: Player, station: string, index: number)
	if self.phase ~= "Service" then
		return
	end
	local slots = self.slots[station]
	local c = slots[index]
	local st = slotState(c, now())
	local held = self.held[player]
	if st == "idle" then
		if not held then
			self:toast(player, "Take an ingredient from a bin first.", "")
		elseif held.cooked then
			self:toast(player, "That's cooked. Take it to its ticket on the pass, or the shelf.", "")
		elseif food(held.food).station ~= station then
			local f = food(held.food)
			self:toast(player, `{f.icon} {f.name} cooks at the {f.station}.`, "bad")
		else
			local stationRefs = self.refs.stations[station]
			local slotRef = stationRefs.slots[index]
			local visual = itemPart(food(held.food), 1.2)
			visual.Anchored = true
			visual.CFrame = slotRef.part.CFrame * CFrame.new(0, 0.4, 0)
			visual.Parent = self.refs.itemFolder
			slots[index] = { food = held.food, start = now(), burnt = false, visual = visual }
			self:setHeld(player, nil)
			self.worked[player] = true
		end
	elseif st == "cooking" then
		local f = food((c :: Cooking).food)
		self:toast(player, `Still cooking · {string.format("%.1f", f.cook - (now() - (c :: Cooking).start))}s`, "")
	elseif st == "ready" then
		if held then
			self:toast(player, "Hands full. Put down what you're carrying first.", "bad")
			return
		end
		(c :: Cooking).visual:Destroy()
		slots[index] = nil
		self:setHeld(player, { food = (c :: Cooking).food, cooked = true })
		self.worked[player] = true
	else -- burnt: the prompt holds 0.4 s to scrape
		(c :: Cooking).visual:Destroy()
		slots[index] = nil
		self.score = math.max(0, self.score - Rules.BURN_CLEAR)
		self.worked[player] = true
		self:toast(player, `🔥 Burnt food scraped. −{Rules.BURN_CLEAR}`, "bad")
	end
	self:refreshSlot(station, index, now())
end

function Shift.refreshSlot(self: any, station: string, index: number, t: number)
	local c = self.slots[station][index]
	local slotRef = self.refs.stations[station].slots[index]
	local st = slotState(c, t)
	slotRef.ring.Color = RING[st]
	slotRef.part:SetAttribute("Food", if c then c.food else nil)
	slotRef.part:SetAttribute("State", st)
	local prompt = slotRef.prompt
	local action, hold = "Start cooking", 0
	if st == "cooking" then
		action = "Check"
	elseif st == "ready" then
		action = "Collect"
	elseif st == "burnt" then
		action, hold = "Clear burnt food", 0.4
	end
	if prompt.ActionText ~= action then
		prompt.ActionText = action
	end
	if prompt.HoldDuration ~= hold then
		prompt.HoldDuration = hold
	end
	local label = self.slotLabels[station][index]
	if c then
		local f = food(c.food)
		local age = t - c.start
		label.Text = if st == "cooking"
			then `{f.icon} {string.format("%.1f", f.cook - age)}s`
			elseif st == "ready" then `{f.icon} READY ✔`
			else `{f.icon} BURNT ✖`
		label.TextColor3 = RING[st]
		if st == "burnt" then
			c.visual.Color = RING.burnt
		end
	else
		label.Text = ""
	end
end

-- Shelf ---------------------------------------------------------------------------------------------------------

function Shift.useShelf(self: any, player: Player, index: number)
	if self.phase ~= "Service" then
		return
	end
	local held = self.held[player]
	local spot = self.shelf[index]
	local ref = self.refs.shelf[index]
	if held then
		if not held.cooked then
			self:toast(player, "Only cooked food goes on the shelf.", "")
		elseif spot then
			self:toast(player, `Shelf {index} is taken. Try another spot.`, "")
		else
			local visual = itemPart(food(held.food), 1.1)
			visual.Anchored = true
			visual.CFrame = ref.part.CFrame * CFrame.new(0, 0.4, 0)
			visual.Parent = self.refs.itemFolder
			self.shelf[index] = { food = held.food, visual = visual }
			self:setHeld(player, nil)
			self.worked[player] = true
		end
	elseif spot then
		spot.visual:Destroy()
		self.shelf[index] = nil
		self:setHeld(player, { food = spot.food, cooked = true })
		self.worked[player] = true
	else
		self:toast(player, `Shelf {index} is empty.`, "")
	end
	self:refreshShelf(index)
end

function Shift.refreshShelf(self: any, index: number)
	local spot = self.shelf[index]
	local ref = self.refs.shelf[index]
	ref.part:SetAttribute("Food", if spot then spot.food else nil)
	if spot then
		local f = food(spot.food)
		ref.prompt.ActionText = "Take"
		ref.prompt.ObjectText = `{f.icon} {f.name} · shelf {index}`
	else
		ref.prompt.ActionText = "Leave"
		ref.prompt.ObjectText = `Shelf {index}`
	end
end

-- Tickets -------------------------------------------------------------------------------------------------------

function Shift.freeSpot(self: any): number?
	local taken = {}
	for _, t in self.tickets do
		taken[t.spot] = true
	end
	for i = 1, #self.refs.pass do
		if not taken[i] then
			return i
		end
	end
	return nil
end

function Shift.ticketAt(self: any, spot: number): Ticket?
	for _, t in self.tickets do
		if t.spot == spot then
			return t
		end
	end
	return nil
end

function Shift.addTicket(self: any, items: { string }, dish: string, who: string, vip: Content.Vip?)
	local spot = self:freeSpot()
	if not spot then
		return
	end
	self.serial += 1
	local t: Ticket = {
		n = self.serial,
		spot = spot,
		items = items,
		plated = {},
		dish = dish,
		who = who,
		vip = vip,
		total = Rules.Patience(#items, vip ~= nil),
		start = now(),
		visuals = {},
	}
	table.insert(self.tickets, t)
	local ref = self.refs.pass[spot]
	ref.paper.Transparency = 0
	ref.paper.Color = if vip then Color3.fromRGB(255, 214, 90) else Color3.fromRGB(252, 250, 240)
	ref.plate.Transparency = 0
	ref.prompt.Enabled = true
	self:refreshTicket(t, now())
end

function Shift.spawnOrdinary(self: any)
	local dish = Content.Dishes[math.random(1, #Content.Dishes)]
	local who = Content.Servers[math.random(1, #Content.Servers)]
	self:addTicket(table.clone(dish.items), dish.name, who, nil)
end

function Shift.spawnVip(self: any, vip: Content.Vip)
	self:addTicket(table.clone(vip.order), vip.name, vip.name, vip)
	local t = self.tickets[#self.tickets]
	if not t or t.vip ~= vip then
		return
	end
	local npc = Npc.Spawn({
		name = vip.id,
		look = { shirt = vip.shirt, pants = Color3.fromRGB(40, 40, 50), prop = vip.prop },
		cframe = CFrame.new(self.refs.hatchInside),
		parent = self.refs.npcFolder,
		walkSpeed = 10,
	})
	t.npc = npc
	local head = npc:FindFirstChild("Head") :: BasePart?
	if head then
		local star = Build.Billboard(head, "⭐ VIP", 2.2, Vector2.new(4, 1))
		star.TextColor3 = Color3.fromRGB(200, 150, 0)
	end
	task.spawn(function()
		Npc.Walk(npc, { self.refs.vipSpot.Position })
		if npc.Parent then
			npc:PivotTo(self.refs.vipSpot)
		end
	end)
	self:toastAll(`⭐ VIP at the pass · {vip.name}: {vip.call}`, "good")
	for _, p in self.players do
		if head then
			sayEv:FireClient(p, head, vip.call)
		end
	end
end

function Shift.refreshTicket(self: any, t: Ticket, tnow: number)
	local ref = self.refs.pass[t.spot]
	local left = math.max(0, t.total - (tnow - t.start))
	local lines = {}
	for _, id in t.items do
		local f = food(id)
		table.insert(lines, (if t.plated[id] then "✅ " else "⬜ ") .. f.icon .. " " .. f.name)
	end
	local head = if t.vip then `⭐ VIP · {t.who}` else `#{t.n} · {t.who}`
	local warn = if left / t.total < 0.3 then "⚠ " else ""
	local text = `<b>{head}</b>\n{t.dish}\n{table.concat(lines, "\n")}\n<b>{warn}⏳ {math.ceil(left)}s</b>`
	local label = self.ticketLabels[t.spot]
	if label.Text ~= text then
		label.Text = text
	end
	local complete = self:isComplete(t)
	local action = if complete then "Ring bell · serve" else "Plate"
	if ref.prompt.ActionText ~= action then
		ref.prompt.ActionText = action
	end
	ref.prompt.ObjectText = if t.vip then `⭐ {t.dish}` else `#{t.n} {t.dish}`
	ref.paper:SetAttribute("Items", table.concat(t.items, ","))
	local plated = {}
	for id in t.plated do
		table.insert(plated, id)
	end
	ref.paper:SetAttribute("Plated", table.concat(plated, ","))
	ref.paper:SetAttribute("Vip", t.vip ~= nil)
	ref.paper:SetAttribute("Left", left)
end

function Shift.isComplete(_self: any, t: Ticket): boolean
	for _, id in t.items do
		if not t.plated[id] then
			return false
		end
	end
	return true
end

function Shift.clearTicket(self: any, t: Ticket)
	local i = table.find(self.tickets, t)
	if i then
		table.remove(self.tickets, i)
	end
	for _, v in t.visuals do
		v:Destroy()
	end
	local ref = self.refs.pass[t.spot]
	ref.paper.Transparency = 1
	ref.plate.Transparency = 1
	ref.prompt.Enabled = false
	ref.paper:SetAttribute("Items", nil)
	ref.paper:SetAttribute("Plated", nil)
	ref.paper:SetAttribute("Vip", nil)
	ref.paper:SetAttribute("Left", nil)
	self.ticketLabels[t.spot].Text = ""
	local npc = t.npc
	if npc then
		task.spawn(function()
			Npc.Walk(npc, { self.refs.hatchInside })
			npc:Destroy()
		end)
	end
end

function Shift.usePass(self: any, player: Player, spot: number)
	if self.phase ~= "Service" then
		return
	end
	local t = self:ticketAt(spot)
	if not t then
		self:toast(player, "No ticket on this plate.", "")
		return
	end
	local held = self.held[player]
	if self:isComplete(t) then
		self:serve(player, t)
		return
	end
	if not held then
		local missing = {}
		for _, id in t.items do
			if not t.plated[id] then
				local f = food(id)
				table.insert(missing, `{f.icon} {f.name}`)
			end
		end
		self:toast(player, "Still needs: " .. table.concat(missing, ", "), "")
		return
	end
	if not held.cooked then
		self:toast(player, "Cook it first! Raw food doesn't go on the plate.", "bad")
		return
	end
	self.worked[player] = true
	local f = food(held.food)
	if table.find(t.items, held.food) and not t.plated[held.food] then
		t.plated[held.food] = true
		local visual = itemPart(f, 0.7)
		visual.Anchored = true
		local count = #t.visuals
		visual.CFrame = self.refs.pass[spot].plate.CFrame
			* CFrame.Angles(0, 0, math.rad(-90))
			* CFrame.new((count - 1) * 0.55, 0.25, 0)
		visual.Parent = self.refs.itemFolder
		table.insert(t.visuals, visual)
		self:setHeld(player, nil)
		if self:isComplete(t) then
			self:toast(player, "✅ All checked! Ring the bell to serve.", "good")
		end
	else
		self:setHeld(player, nil)
		self.score = math.max(0, self.score - Rules.WASTE)
		self.wasted += 1
		self:toast(player, `✗ {f.icon} {f.name} isn't needed on that ticket. −{Rules.WASTE}`, "bad")
		self:chefLine("waste")
	end
	self:refreshTicket(t, now())
end

function Shift.serve(self: any, player: Player, t: Ticket)
	local tnow = now()
	local speed = math.max(0, t.total - (tnow - t.start)) / t.total
	local vip = t.vip
	local pts = Rules.Points(speed, self.streak, vip ~= nil)
	self.score += pts
	self.streak += 1
	self.bestStreak = math.max(self.bestStreak, self.streak)
	self.served += 1
	self.worked[player] = true
	self:clearTicket(t)
	self:toastAll(`🔔 {t.dish} served · +{pts}{if self.streak > 1 then `  combo ×{self.streak}` else ""}`, "good")
	if vip then
		self.vipServed += 1
		self:toastAll(`⭐ {vip.name}: {vip.after}`, "good")
	elseif self.served % 3 == 1 then
		self:chefLine("good")
	end
end

-- Clock ----------------------------------------------------------------------------------------------------------

function Shift.tick(self: any)
	local tnow = now()
	local elapsed = tnow - self.t0
	if elapsed < 0 then
		self:refreshBoard(0)
		return
	end

	-- Ordinary tickets: one at 0, the next 1.6 s later, then the shrinking interval.
	if elapsed >= self.nextSpawn then
		if #self.tickets < Rules.MAX_OPEN then
			self:spawnOrdinary()
		end
		self.attempts += 1
		local gap = if self.attempts == 1
			then Rules.FIRST_FOLLOWUP
			else Rules.Interval(self.attempts - 2, math.max(1, #self.players))
		self.nextSpawn = elapsed + gap
	end

	-- VIPs bypass the cap; announced 3.5 s early.
	for i, at in Rules.VIP_TIMES do
		local vip = self.vips[i]
		if not self.vipAnnounced[i] and elapsed >= at - Rules.VIP_ANNOUNCE then
			self.vipAnnounced[i] = true
			self:toastAll(`⭐ VIP arriving · {vip.name}, {vip.role}`, "good")
		end
		if not self.vipSpawned[i] and elapsed >= at then
			self.vipSpawned[i] = true
			self:spawnVip(vip)
		end
	end

	-- Expiry.
	for _, t in table.clone(self.tickets) :: { Ticket } do
		if tnow - t.start >= t.total then
			if t.vip then
				self.vipWalked = t.vip
				self:clearTicket(t)
				self:chefLine("walk")
				self:final()
				return
			end
			self.score = math.max(0, self.score - Rules.EXPIRY)
			self.streak = 0
			self.walkouts += 1
			self:clearTicket(t)
			self:toastAll(`😞 {t.who}'s {t.dish} went cold and the table walked. −{Rules.EXPIRY}`, "bad")
			self:chefLine("walk")
		else
			self:refreshTicket(t, tnow)
		end
	end

	-- Slots: detect burning and refresh rings and labels.
	for station, slots in self.slots do
		for i = 1, 2 do
			local c = slots[i]
			if c and not c.burnt and slotState(c, tnow) == "burnt" then
				c.burnt = true
				self.burnt += 1
				self:chefLine("burn")
			end
			self:refreshSlot(station, i, tnow)
		end
	end

	self:refreshBoard(elapsed)
	if elapsed >= Rules.SHIFT_SECONDS then
		self:final()
	end
end

function Shift.refreshBoard(self: any, elapsed: number)
	local left = math.max(0, Rules.SHIFT_SECONDS - elapsed)
	local clock = string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60))
	local text =
		`⏱ {clock}   SCORE {self.score}   COMBO ×{self.streak}   ⭐ VIP {self.vipServed}/{#Rules.VIP_TIMES}`
	if self.refs.boardLabel.Text ~= text then
		self.refs.boardLabel.Text = text
	end
	for _, p in self.players do
		p:SetAttribute("JobStatus", text)
	end
end

-- Prompts and UI scaffolding ------------------------------------------------------------------------------------

function Shift.setPromptsEnabled(self: any, on: boolean)
	local refs = self.refs
	for _, station in refs.stations do
		for _, bin in station.bins do
			bin.prompt.Enabled = on
		end
		for _, slot in station.slots do
			slot.prompt.Enabled = on
		end
	end
	for _, s in refs.shelf do
		s.prompt.Enabled = on
	end
	for _, s in refs.pass do
		s.prompt.Enabled = false
	end
	if on and not self.slotLabels then
		self.slotLabels = {}
		for name, station in refs.stations do
			self.slotLabels[name] = {}
			for i, slot in station.slots do
				local label = Build.Billboard(slot.ring, "", 1.4, Vector2.new(4, 1))
				local gui = label.Parent :: Instance
				gui.Name = "SlotLabel"
				self.slotLabels[name][i] = label
			end
		end
		self.ticketLabels = {}
		for i, spot in refs.pass do
			local label = Build.Text(spot.paper, "", {
				face = Enum.NormalId.Back,
				color = C.Navy,
				font = Enum.Font.GothamBold,
				padding = 6,
				scaled = true,
			})
			local gui = label.Parent :: Instance
			gui.Name = "TicketText"
			self.ticketLabels[i] = label
		end
	end
end

-- End of service --------------------------------------------------------------------------------------------------

function Shift.final(self: any)
	if self.phase ~= "Service" then
		return
	end
	self.phase = "Final"
	-- Unresolved ordinary tickets freeze without penalty (GDD §4 step 5).
	for _, p in self.players do
		self:setHeld(p, nil)
		p:SetAttribute("JobLine", nil)
	end
	self:setPromptsEnabled(false)
	local payout = Rules.Payout(self.score, self.vipWalked ~= nil)
	local walked = self.vipWalked
	for _, p in self.players do
		local settlement = if self.worked[p]
			then self.hooks.settle(p, payout, self.receipt, self.teamSize, self.score)
			else { amount = 0, slam = 0, balance = p:GetAttribute("Gold") or 0, best = false }
		finalEv:FireClient(p, {
			icon = if walked then "💔" else "🍳",
			title = if walked then "A VIP WALKED OUT" else "SERVICE COMPLETE",
			summary = (if walked then `{walked.name} left without eating, so service ended early.\n` else "")
				.. `{self.served} tickets served · best combo ×{self.bestStreak} · VIPs {self.vipServed}/{#Rules.VIP_TIMES} · walkouts {self.walkouts} · burnt {self.burnt} · wasted {self.wasted}`,
			observed = not self.worked[p],
			best = settlement.best,
			teamSize = self.teamSize,
			revolt = walked ~= nil,
			served = self.served,
			perfect = 0,
			avgSeconds = 0,
			points = self.score,
			satisfaction = 0,
			gold = settlement.amount,
			slam = settlement.slam,
			balance = settlement.balance,
			lesson = Content.Lesson,
			module = "H308",
		})
	end
	self.refs.boardLabel.Text = if walked
		then `SERVICE OVER · ⭐ {walked.name} WALKED · SCORE {self.score}`
		else `SERVICE COMPLETE · SCORE {self.score} · THANK YOU, CHEFS!`
end

function Shift.removePlayer(self: any, player: Player)
	local i = table.find(self.players, player)
	if not i then
		return
	end
	self:setHeld(player, nil)
	table.remove(self.players, i)
	if player.Parent then
		player:SetAttribute("JobLine", nil)
		player:SetAttribute("JobStatus", nil)
	end
end

function Shift.close(self: any)
	self.closed = true
	self.phase = "Closed"
	for _, p in table.clone(self.players) do
		self:removePlayer(p)
	end
	for _, t in table.clone(self.tickets) :: { Ticket } do
		t.npc = nil
		self:clearTicket(t)
	end
	self:setPromptsEnabled(false)
	self.refs.itemFolder:ClearAllChildren()
	self.refs.npcFolder:ClearAllChildren()
	for name, slots in self.slots do
		slots[1], slots[2] = nil, nil
		for idx = 1, 2 do
			self:refreshSlot(name, idx, now())
		end
	end
	for idx in self.refs.shelf do
		self.shelf[idx] = nil
		self:refreshShelf(idx)
	end
	self.refs.boardLabel.Text = "THE PASS · H308 · clock in at the door"
end

return Shift
