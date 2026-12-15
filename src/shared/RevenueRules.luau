--!strict
-- Pure rules for the Revenue Office · H323 (docs/GDD.md §6 "Demand and stayovers", §2 settlement).
-- Random draws come from the Random object passed in, so a seeded week replays exactly.

local Revenue = {}

Revenue.NIGHTS = 7
Revenue.PEAK = 1.22
Revenue.SALE_CHANCE = 0.6
Revenue.WINDOWS = 100

export type HotelLike = { rooms: number, min: number, max: number, anchor: number }
export type Group = { rooms: number, rate: number, nightsLeft: number } -- nightsLeft: future nights still held
export type NightResult = {
	night: number,
	price: number,
	anchor: number,
	competitor: number,
	locked: number,
	lockedRevenue: number,
	available: number,
	sold: number,
	revenue: number,
	revpar: number,
	threeNight: number,
	twoNight: number,
	share: number,
}

function Revenue.Round(x: number): number
	return math.floor(x + 0.5)
end

function Revenue.Step(h: HotelLike): number
	return if h.max > 1200 then 25 else 5
end

-- Snaps a price to the nearest legal step counted from the minimum, inside the hotel's range.
function Revenue.Snap(h: HotelLike, price: number): number
	local step = Revenue.Step(h)
	local p = h.min + Revenue.Round((price - h.min) / step) * step
	while p > h.max do
		p -= step
	end
	return math.max(h.min, p)
end

-- Opening price: 90% of base anchor rounded to five, then snapped.
function Revenue.StartPrice(h: HotelLike): number
	return Revenue.Snap(h, Revenue.Round(0.9 * h.anchor / 5) * 5)
end

-- Event plan for the Friday-first week: one major event Monday–Wednesday (nights 4–6) and, with 60%
-- probability, the sale on one of Friday–Sunday (nights 1–3). Returns night → event index ("sale" or 1..n).
function Revenue.PlanWeek(rng: Random, majorCount: number): { [number]: any }
	local plan: { [number]: any } = {}
	plan[rng:NextInteger(4, 6)] = rng:NextInteger(1, majorCount)
	if rng:NextNumber() < Revenue.SALE_CHANCE then
		plan[rng:NextInteger(1, 3)] = "sale"
	end
	return plan
end

function Revenue.IsPeak(night: number): boolean
	return night == 1 or night == 2
end

-- Tonight's demand anchor A.
function Revenue.Anchor(h: HotelLike, night: number, eventMult: number?): number
	return h.anchor * (if Revenue.IsPeak(night) then Revenue.PEAK else 1) * (eventMult or 1)
end

-- Competitor average C, drawn once per night.
function Revenue.Competitor(anchor: number, rng: Random): number
	return Revenue.Round(anchor * (0.85 + 0.3 * rng:NextNumber()))
end

-- Projected share of available rooms that sells at price P.
function Revenue.Share(price: number, anchor: number, competitor: number): number
	local share = 1 / (1 + math.exp((price - anchor) / (0.22 * anchor)))
	local adjust = math.clamp((competitor - price) / (4 * anchor), -0.12, 0.12)
	return math.clamp(share * (1 + adjust), 0, 1)
end

function Revenue.Locked(groups: { Group }): (number, number)
	local rooms, revenue = 0, 0
	for _, g in groups do
		rooms += g.rooms
		revenue += g.rooms * g.rate
	end
	return rooms, revenue
end

-- Revenue for a night: new sales at tonight's price plus each continuing group at its booked rate.
function Revenue.NightRevenue(sold: number, price: number, groups: { Group }): number
	local _, lockedRevenue = Revenue.Locked(groups)
	return sold * price + lockedRevenue
end

-- Opens one night. `groups` are the stays continuing into tonight; returns the result and the groups that
-- continue into tomorrow (existing groups advanced, expired stays removed, tonight's long stays added).
function Revenue.OpenNight(
	h: HotelLike,
	night: number,
	price: number,
	anchor: number,
	competitor: number,
	groups: { Group },
	rng: Random
): (NightResult, { Group })
	local locked, lockedRevenue = Revenue.Locked(groups)
	local available = math.max(0, h.rooms - locked)
	local share = Revenue.Share(price, anchor, competitor)
	local sold = math.clamp(Revenue.Round(available * share * (0.92 + 0.16 * rng:NextNumber())), 0, available)
	local revenue = sold * price + lockedRevenue

	local nextGroups = {}
	for _, g in groups do
		if g.nightsLeft > 1 then
			table.insert(nextGroups, { rooms = g.rooms, rate = g.rate, nightsLeft = g.nightsLeft - 1 })
		end
	end
	local future = Revenue.NIGHTS - night
	local three = if future >= 2 then Revenue.Round(0.15 * sold) else 0
	local two = if future >= 1 then math.min(Revenue.Round(0.30 * sold), sold - three) else 0
	if three > 0 then
		table.insert(nextGroups, { rooms = three, rate = price, nightsLeft = 2 })
	end
	if two > 0 then
		table.insert(nextGroups, { rooms = two, rate = price, nightsLeft = 1 })
	end

	return {
		night = night,
		price = price,
		anchor = anchor,
		competitor = competitor,
		locked = locked,
		lockedRevenue = lockedRevenue,
		available = available,
		sold = sold,
		revenue = revenue,
		revpar = revenue / h.rooms,
		threeNight = three,
		twoNight = two,
		share = share,
	},
		nextGroups
end

-- Windows on the 10 × 10 model: gold for new sales, blue for carryovers, the rest unlit.
function Revenue.Windows(h: HotelLike, sold: number, locked: number): (number, number)
	local blue = Revenue.Round(Revenue.WINDOWS * locked / h.rooms)
	local gold = math.min(Revenue.WINDOWS - blue, Revenue.Round(Revenue.WINDOWS * sold / h.rooms))
	return gold, blue
end

-- Gold for the week: round 520 × mean RevPAR ÷ base anchor, clamped to 60–450.
function Revenue.Payout(meanRevpar: number, baseAnchor: number): number
	return math.clamp(Revenue.Round(520 * meanRevpar / baseAnchor), 60, 450)
end

-- Lecturer note for one night (GDD §6 "What this trains").
function Revenue.Coach(r: NightResult, rooms: number, eventNight: boolean): string
	if eventNight and r.locked > 0.3 * rooms then
		return string.format(
			"Event night, but %d rooms (%d%%) were already locked at an average S$%d. A minimum stay on the nights before could have kept them for tonight's prices.",
			r.locked,
			Revenue.Round(100 * r.locked / rooms),
			Revenue.Round(r.lockedRevenue / math.max(1, r.locked))
		)
	end
	if r.available > 0 and r.share >= 0.95 then
		return "You sold almost every room you could. Demand would have taken a higher price. Try raising it."
	end
	if (r.sold + r.locked) / rooms < 0.42 then
		return string.format(
			"Dark rooms: only %d%% occupied tonight. An empty room earns nothing. Was the price above what guests would pay?",
			Revenue.Round(100 * (r.sold + r.locked) / rooms)
		)
	end
	return "Nicely balanced: good occupancy without giving the rooms away."
end

return Revenue
