--!strict
-- Revenue Office service (H323, docs/GDD.md §6). Solo: one manager per office copy. The server owns the hotel
-- draw, the event plan, competitor prices, sales rolls, the ledger and the payout; the client only sends a price
-- for the night it is looking at, and each night commits once.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Content = require(ReplicatedStorage.Shared.Content.Revenue)
local Economy = require(script.Parent.Economy)
local Jobs = require(script.Parent.Jobs)
local Net = require(ReplicatedStorage.Shared.Net)
local Npc = require(script.Parent.Npc)
local Records = require(script.Parent.Records)
local RevenueRoom = require(script.Parent.World.RevenueRoom)
local Rules = require(ReplicatedStorage.Shared.RevenueRules)

local toastEv = Net.Event("Toast")
local sayEv = Net.Event("Say")
local stateEv = Net.Event("RevenueState")
local finalEv = Net.Event("FinalReport")

type Row = Rules.NightResult & { day: string, event: string? }

type Week = {
	player: Player,
	refs: RevenueRoom.RevenueRefs,
	phase: string, -- Draw | Spinning | Pricing | Final
	hotel: Content.Hotel?,
	story: Content.Story?,
	plan: { [number]: any },
	night: number,
	anchor: number,
	competitor: number,
	groups: { Rules.Group },
	ledger: { Row },
	price: number?,
	rng: Random,
	receipt: string,
	worked: boolean,
	tutor: Model?,
	order: { number }, -- shuffled window order
	coach: string?,
	toldTutor: boolean,
}

type Copy = { refs: RevenueRoom.RevenueRefs, week: Week? }

local Revenue = {}

local copies: { Copy } = {}
local weekOf: { [Player]: Week } = {}
local hubArrival: CFrame = CFrame.new(40, 3, -7)

local function teleport(player: Player, cf: CFrame)
	local character = player.Character
	if character then
		character:PivotTo(cf)
	end
end

local function eventOf(week: Week, night: number): Content.Event?
	local e = week.plan[night]
	if e == "sale" then
		return Content.Sale
	elseif e then
		return Content.Events[e]
	end
	return nil
end

local function tutorSays(week: Week, line: string)
	local head = week.tutor and week.tutor:FindFirstChild("Head")
	if head then
		sayEv:FireClient(week.player, head, line)
	end
end

-- Tonight's anchor and competitor are drawn once, when the night comes up; changing price never redraws them.
local function beginNight(week: Week)
	local hotel = week.hotel :: Content.Hotel
	local ev = eventOf(week, week.night)
	week.anchor = Rules.Anchor(hotel, week.night, if ev then ev.mult else nil)
	week.competitor = Rules.Competitor(week.anchor, week.rng)
end

local function paintCalendar(week: Week)
	for i, label in week.refs.calendar do
		local ev = eventOf(week, i)
		local tile = week.refs.calendarTiles[i]
		local done = i < week.night or week.phase == "Final"
		local current = i == week.night and week.phase == "Pricing"
		local lines = { `<b>{Content.Short[i]}</b>` }
		if Rules.IsPeak(i) then
			table.insert(lines, "PEAK")
		end
		if ev then
			table.insert(lines, ev.icon)
		end
		if done and week.ledger[i] then
			table.insert(lines, "✔")
		end
		label.Text = table.concat(lines, "\n")
		tile.Color = if current
			then Color3.fromRGB(125, 194, 66)
			elseif ev then Color3.fromRGB(255, 220, 130)
			elseif done then Color3.fromRGB(215, 215, 215)
			else Color3.new(1, 1, 1)
	end
end

local function paintWindows(week: Week, gold: number, blue: number)
	for i, idx in week.order do
		local w = week.refs.windows[idx]
		if i <= blue then
			w.Color = RevenueRoom.WINDOW_BLUE
			w.Transparency = 0
		elseif i <= blue + gold then
			w.Color = RevenueRoom.WINDOW_GOLD
			w.Transparency = 0
		else
			w.Color = RevenueRoom.WINDOW_DARK
			w.Transparency = 0.6
		end
	end
end

-- Before a night opens, the model shows the rooms already held by stayovers (blue).
local function paintLocked(week: Week)
	local hotel = week.hotel :: Content.Hotel
	local locked = Rules.Locked(week.groups)
	local _, blue = Rules.Windows(hotel, 0, locked)
	paintWindows(week, 0, blue)
end

local function sendDesk(week: Week)
	local hotel = week.hotel
	if not hotel then
		return
	end
	local ev = eventOf(week, week.night)
	local locked = Rules.Locked(week.groups)
	local rows = {}
	for _, r in week.ledger do
		table.insert(rows, {
			day = r.day,
			event = r.event,
			price = r.price,
			sold = r.sold,
			locked = r.locked,
			revenue = r.revenue,
			revpar = r.revpar,
		})
	end
	stateEv:FireClient(week.player, {
		kind = "desk",
		hotel = {
			id = hotel.id,
			name = hotel.name,
			crest = hotel.crest,
			archetype = hotel.archetype,
			rooms = hotel.rooms,
			min = hotel.min,
			max = hotel.max,
			anchor = hotel.anchor,
			step = Rules.Step(hotel),
		},
		night = week.night,
		nights = Rules.NIGHTS,
		day = Content.Days[week.night],
		peak = Rules.IsPeak(week.night),
		event = if ev then { name = ev.name, icon = ev.icon, mult = ev.mult } else nil,
		anchor = week.anchor,
		competitor = week.competitor,
		locked = locked,
		available = hotel.rooms - locked,
		price = week.price or Rules.StartPrice(hotel),
		ledger = rows,
		coach = week.coach,
		done = week.phase ~= "Pricing",
	})
end

local function sendLetter(week: Week)
	local hotel, story = week.hotel, week.story
	if not hotel or not story then
		return
	end
	stateEv:FireClient(week.player, {
		kind = "letter",
		title = story.title,
		letter = (string.gsub(story.letter, "{H}", hotel.name)),
		hotel = hotel.name,
		crest = hotel.crest,
		archetype = hotel.archetype,
		rooms = hotel.rooms,
		range = `S${hotel.min}–{hotel.max}`,
		anchor = hotel.anchor,
		story = hotel.story,
		fact = hotel.fact,
	})
end

local function final(week: Week)
	week.phase = "Final"
	paintCalendar(week)
	local hotel = week.hotel :: Content.Hotel
	local total, sum = 0, 0
	local biggest: Row? = nil
	for _, r in week.ledger do
		total += r.revenue
		sum += r.revpar
		if r.locked > 0 and (not biggest or r.locked > biggest.locked) then
			biggest = r
		end
	end
	local mean = sum / Rules.NIGHTS
	local payout = Rules.Payout(mean, hotel.anchor)
	local score = Rules.Round(mean)
	local key = `Revenue_{hotel.id}`
	local settlement = if week.worked
		then Economy.Settle(week.player, "Revenue", payout, week.receipt, { key = key, score = score })
		else {
			amount = 0,
			slam = 0,
			balance = week.player:GetAttribute("Gold") or 0,
			best = false,
			duplicate = false,
		}
	if week.worked and not settlement.duplicate then
		Records.Submit(week.player, key, score)
	end
	local lockIn = if biggest
		then string.format(
			"Your biggest lock-in was %s: %d rooms were already held by guests who booked at an average S$%d on earlier nights, while that night's demand anchor was S$%d. ",
			biggest.day,
			biggest.locked,
			Rules.Round(biggest.lockedRevenue / biggest.locked),
			Rules.Round(biggest.anchor)
		)
		else ""
	finalEv:FireClient(week.player, {
		icon = "📈",
		title = `WEEK CLOSED · {string.upper(hotel.name)}`,
		summary = string.format(
			"%s · %d rooms · seven-night revenue S$%s · average RevPAR S$%.2f",
			hotel.archetype,
			hotel.rooms,
			tostring(Rules.Round(total)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""),
			mean
		),
		observed = not week.worked,
		best = settlement.best,
		teamSize = 1,
		revolt = false,
		served = Rules.NIGHTS,
		perfect = 0,
		avgSeconds = 0,
		points = score,
		unit = "RevPAR",
		satisfaction = 0,
		gold = settlement.amount,
		slam = settlement.slam,
		balance = settlement.balance,
		lesson = lockIn
			.. "Stayovers are rooms you can no longer reprice. RevPAR is revenue divided by ALL rooms, so an empty room and a cheap room both pull it down. Price each night for the rooms you can still sell.",
		module = "H323",
	})
	tutorSays(week, "Good week. Remember: every stayover was priced on the night it booked.")
	sendDesk(week)
end

local function openNight(week: Week, night: any, price: any)
	if week.phase ~= "Pricing" or night ~= week.night or typeof(price) ~= "number" or price ~= price then
		return -- stale or repeated confirmation: commit once
	end
	local hotel = week.hotel :: Content.Hotel
	local p = Rules.Snap(hotel, price)
	local result, nextGroups =
		Rules.OpenNight(hotel, week.night, p, week.anchor, week.competitor, week.groups, week.rng)
	local ev = eventOf(week, week.night)
	local row = table.clone(result) :: any
	row.day = Content.Days[week.night]
	row.event = if ev then ev.icon .. " " .. ev.name else nil
	table.insert(week.ledger, row)
	week.groups = nextGroups
	week.price = p
	week.worked = true
	local gold, blue = Rules.Windows(hotel, result.sold, result.locked)
	paintWindows(week, gold, blue)
	week.coach = Rules.Coach(result, hotel.rooms, ev ~= nil)
	week.refs.screenLabel.Text = string.format(
		"%s · sold %d · stayovers %d · RevPAR S$%.2f",
		Content.Short[week.night],
		result.sold,
		result.locked,
		result.revpar
	)
	toastEv:FireClient(
		week.player,
		string.format(
			"🛎️ %s: %d new sales at S$%d + %d stayovers · RevPAR S$%.2f",
			Content.Days[week.night],
			result.sold,
			p,
			result.locked,
			result.revpar
		),
		"good"
	)
	tutorSays(week, week.coach :: string)
	if week.night >= Rules.NIGHTS then
		final(week)
		return
	end
	week.night += 1
	beginNight(week)
	paintCalendar(week)
	sendDesk(week)
	-- Show tonight's carryovers once the player has had a moment to read last night's lights.
	task.delay(2.5, function()
		if week.phase == "Pricing" and weekOf[week.player] == week then
			paintLocked(week)
		end
	end)
end

local function drawHotel(week: Week)
	if week.phase ~= "Draw" then
		return
	end
	week.phase = "Spinning"
	local refs = week.refs
	local hotel = Content.Hotels[week.rng:NextInteger(1, #Content.Hotels)]
	local story = Content.Stories[week.rng:NextInteger(1, #Content.Stories)]
	-- Reel ticks: the crest flicks through hotels while the drum turns.
	local start = refs.drum.CFrame
	local tween = TweenService:Create(
		refs.drum,
		TweenInfo.new(2.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ CFrame = start * CFrame.Angles(math.rad(-720), 0, 0) }
	)
	tween:Play()
	for i = 1, 14 do
		refs.drumLabel.Text = Content.Hotels[(i * 5) % #Content.Hotels + 1].crest
		task.wait(0.05 + i * 0.01)
	end
	refs.drum.CFrame = start
	if weekOf[week.player] ~= week then
		return
	end
	week.hotel = hotel
	week.story = story
	week.plan = Rules.PlanWeek(week.rng, #Content.Events)
	week.price = Rules.StartPrice(hotel)
	refs.drumLabel.Text = hotel.crest
	refs.modelLabel.Text = string.upper(hotel.name) .. ` · {hotel.rooms} ROOMS`
	refs.screenLabel.Text = `{hotel.name}\nSit at the terminal to price Friday`
	week.phase = "Pricing"
	beginNight(week)
	paintCalendar(week)
	paintWindows(week, 0, 0)
	refs.filePrompt.Enabled = true
	refs.seatPrompt.Enabled = true
	refs.drumPrompt.Enabled = false
	toastEv:FireClient(
		week.player,
		`🏨 You're the new revenue manager at {hotel.name}! Read your letter, then sit at the terminal.`,
		"good"
	)
	sendLetter(week)
end

local function sit(week: Week)
	if week.phase ~= "Pricing" and week.phase ~= "Final" then
		return
	end
	teleport(week.player, week.refs.seatSpot)
	sendDesk(week)
	if not week.toldTutor then
		week.toldTutor = true
		tutorSays(week, Content.TutorLine)
	end
end

local function resetRoom(refs: RevenueRoom.RevenueRefs)
	refs.drumPrompt.Enabled = false
	refs.filePrompt.Enabled = false
	refs.seatPrompt.Enabled = false
	refs.tutorPrompt.Enabled = false
	refs.drumLabel.Text = "?"
	refs.modelLabel.Text = "YOUR HOTEL"
	refs.screenLabel.Text = "H323 · draw a hotel to begin"
	for _, w in refs.windows do
		w.Color = RevenueRoom.WINDOW_DARK
		w.Transparency = 0.6
	end
	for i, label in refs.calendar do
		label.Text = `<b>{Content.Short[i]}</b>`
		refs.calendarTiles[i].Color = Color3.new(1, 1, 1)
	end
	refs.npcFolder:ClearAllChildren()
end

local function sendHome(player: Player)
	weekOf[player] = nil
	if player.Parent then
		stateEv:FireClient(player, nil)
		player:SetAttribute("Room", "Campus")
		teleport(player, hubArrival)
	end
end

local function release(copy: Copy)
	local week = copy.week
	copy.week = nil
	if week then
		if weekOf[week.player] == week then
			sendHome(week.player)
		end
	end
	resetRoom(copy.refs)
	Jobs.NotifyReleased("Revenue")
end

function Revenue.InWeek(player: Player): boolean
	return weekOf[player] ~= nil
end

function Revenue.Start(players: { Player }): boolean
	local player = players[1]
	if not player then
		return false
	end
	for _, copy in copies do
		if not copy.week then
			local refs = copy.refs
			resetRoom(refs)
			local order = {}
			for i = 1, #refs.windows do
				table.insert(order, i)
			end
			local rng = Random.new()
			for i = #order, 2, -1 do
				local j = rng:NextInteger(1, i)
				order[i], order[j] = order[j], order[i]
			end
			local week: Week = {
				player = player,
				refs = refs,
				phase = "Draw",
				hotel = nil,
				story = nil,
				plan = {},
				night = 1,
				anchor = 0,
				competitor = 0,
				groups = {},
				ledger = {},
				price = nil,
				rng = rng,
				receipt = "Revenue-" .. HttpService:GenerateGUID(false),
				worked = false,
				tutor = nil,
				order = order,
				coach = nil,
				toldTutor = false,
			}
			week.tutor = Npc.Spawn({
				name = "REV-TUTOR-01",
				look = {
					shirt = Color3.fromRGB(125, 194, 66),
					pants = Color3.fromRGB(40, 50, 70),
					skin = Color3.fromRGB(255, 214, 120),
					prop = "Clipboard",
				},
				cframe = refs.tutorSpot,
				parent = refs.npcFolder,
				anchored = true,
			})
			copy.week = week
			weekOf[player] = week
			refs.drumPrompt.Enabled = true
			refs.tutorPrompt.Enabled = true
			player:SetAttribute("Room", "Revenue Office · H323")
			teleport(player, refs.playerSpawn)
			toastEv:FireClient(
				player,
				"Pull the assignment drum's lever (left wall) to find out which hotel you run.",
				""
			)
			return true
		end
	end
	return false
end

function Revenue.Init(refsList: { RevenueRoom.RevenueRefs }, arrival: CFrame)
	hubArrival = arrival
	for _, h in Content.Hotels do
		Records.AddTab({ key = `Revenue_{h.id}`, title = `RevPAR · {h.name}`, unit = "S$" })
	end
	Jobs.Register("Revenue", { maxPlayers = 1, start = Revenue.Start, inRound = Revenue.InWeek })

	for _, refs in refsList do
		local copy: Copy = { refs = refs, week = nil }
		table.insert(copies, copy)
		resetRoom(refs)
		local function mine(player: Player): Week?
			local week = copy.week
			if week and week.player == player then
				return week
			end
			return nil
		end
		refs.drumPrompt.Triggered:Connect(function(player)
			local week = mine(player)
			if week then
				drawHotel(week)
			end
		end)
		refs.filePrompt.Triggered:Connect(function(player)
			local week = mine(player)
			if week then
				sendLetter(week)
			end
		end)
		refs.seatPrompt.Triggered:Connect(function(player)
			local week = mine(player)
			if week then
				sit(week)
			end
		end)
		refs.tutorPrompt.Triggered:Connect(function(player)
			local week = mine(player)
			if week then
				tutorSays(week, week.coach or Content.TutorLine)
			end
		end)
		refs.entryPrompt.Triggered:Connect(function(player)
			local week = mine(player)
			if week then
				if week.phase ~= "Final" then
					toastEv:FireClient(player, "You left mid-week — no Gold this time.", "bad")
				end
				release(copy)
			else
				sendHome(player)
			end
		end)
	end

	Net.Event("RevenueAction").OnServerEvent:Connect(function(player, kind, night, price)
		local week = weekOf[player]
		if week and kind == "open" then
			openNight(week, night, price)
		end
	end)
	Net.Event("ReturnToCampus").OnServerEvent:Connect(function(player)
		local week = weekOf[player]
		if week and week.phase == "Final" then
			for _, copy in copies do
				if copy.week == week then
					release(copy)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		for _, copy in copies do
			if copy.week and copy.week.player == player then
				release(copy)
			end
		end
	end)
end

return Revenue
