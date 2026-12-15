--!strict
-- Pure Front Desk rules (no world access): guest generation, grading and payout.
-- Every number here comes from docs/GDD.md §2 and §5. Randomness always goes through the Random passed in.

local Content = require(script.Parent.Content.FrontDesk)

export type Grade = "best" | "ok" | "bad"
export type Kind = "checkin" | "checkout" | "route" | "recovery"

export type Key = { no: number, roomType: string, view: string, smoking: boolean, ok: boolean }
export type Choice = { text: string, grade: Grade, why: string? }

export type Guest = {
	kind: Kind,
	name: string,
	request: string, -- what the guest says at the counter
	tag: string, -- short label shown above the guest
	choices: { Choice }, -- shuffled; grade is never sent to clients
	keys: { Key }?, -- check-in only
	case: Content.Case?, -- recovery only
	patience: number, -- seconds, starts when the guest reaches the counter
}

local Rules = {}

Rules.DayLength = { 75, 67, 59 } -- seconds of service per day
Rules.BasePatience = { 24, 20, 16 } -- per day
Rules.RecoveryBonus = 6
Rules.Days = 3
Rules.ReplaceChance = 0.9 -- after an answer; after a timeout always replace
Rules.DayRecovery = 10 -- satisfaction recovered between days

Rules.Points = { best = 10, ok = 4, bad = 1, timeout = 0 }
Rules.Satisfaction = { best = 3, ok = -3, bad = -13, timeout = -13 }

local SAT_BANDS = { 90, 75, 55, 35 }
local SERVICE_BANDS = { 85, 70, 50, 30 }
local SPEED_LIMITS = { 6, 9, 12, 16 } -- strictly below these averages for S/A/B/C
local LETTERS = { "S", "A", "B", "C" }

-- Nearest integer, halves up (GDD §2).
function Rules.Round(x: number): number
	return math.floor(x + 0.5)
end

function Rules.InitialGuests(desks: number): number
	return 3 + desks -- 4 / 5 / 6 for 1 / 2 / 3 desks
end

function Rules.MaxGuests(desks: number): number
	return 4 + desks -- 5 / 6 / 7 including active guests
end

function Rules.Patience(day: number, kind: Kind): number
	return Rules.BasePatience[day] + (kind == "recovery" and Rules.RecoveryBonus or 0)
end

local function pick<T>(rng: Random, list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

function Rules.Shuffle<T>(rng: Random, list: { T }): { T }
	local out = table.clone(list)
	for i = #out, 2, -1 do
		local j = rng:NextInteger(1, i)
		out[i], out[j] = out[j], out[i]
	end
	return out
end

-- A fresh deck of incident cases for one day: drawn without replacement, then sampled freely.
function Rules.NewCaseDeck(rng: Random): { Content.Case }
	return Rules.Shuffle(rng, Content.Cases)
end

local function buildKeys(rng: Random, roomType: string, view: string, smoking: boolean): { Key }
	local used: { [number]: boolean } = {}
	local function freshNumber(): number
		local n
		repeat
			n = rng:NextInteger(200, 599)
		until not used[n]
		used[n] = true
		return n
	end
	local keys: { Key } = {
		{ no = freshNumber(), roomType = roomType, view = view, smoking = smoking, ok = true },
	}
	while #keys < 4 do
		local t, v, s = pick(rng, Content.RoomTypes), pick(rng, Content.Views), rng:NextNumber() < 0.25
		if not (t == roomType and v == view and s == smoking) then
			table.insert(keys, { no = freshNumber(), roomType = t, view = v, smoking = s, ok = false })
		end
	end
	return Rules.Shuffle(rng, keys)
end

function Rules.KeyLabel(k: Key): string
	return `Rm {k.no} · {k.roomType} · {k.view} view · {k.smoking and "Smoking" or "Non-smoking"}`
end

-- forceKind lets the tutorial guarantee a check-in as the very first guest.
function Rules.MakeGuest(rng: Random, day: number, deck: { Content.Case }, forceKind: Kind?): Guest
	local name = "Mr/Ms " .. pick(rng, Content.Surnames)
	local kind: Kind = forceKind or "checkin"
	if not forceKind then
		local roll = rng:NextNumber()
		kind = if roll < 0.40
			then "checkin"
			elseif roll < 0.55 then "checkout"
			elseif roll < 0.75 then "route"
			else "recovery"
	end

	local guest: Guest = {
		kind = kind,
		name = name,
		request = "",
		tag = "",
		choices = {},
		patience = Rules.Patience(day, kind),
	}

	if kind == "checkin" then
		local roomType, view, smoking = pick(rng, Content.RoomTypes), pick(rng, Content.Views), rng:NextNumber() < 0.2
		guest.tag = "Check-in"
		guest.request = `"Checking in! I booked a {roomType}, {view} view, {smoking and "smoking" or "non-smoking"}."`
		local keys = buildKeys(rng, roomType, view, smoking)
		guest.keys = keys
		for _, k in keys do
			table.insert(guest.choices, {
				text = Rules.KeyLabel(k),
				grade = if k.ok then "best" else "bad",
				why = if k.ok then nil else Content.RoutineCoaching.checkin,
			})
		end
	elseif kind == "checkout" then
		local nights = rng:NextInteger(1, 3)
		local rate = pick(rng, Content.CheckoutRates)
		local extra = pick(rng, Content.CheckoutExtras)
		local correct = nights * rate + extra
		guest.tag = "Check-out"
		guest.request = `"Checking out — {nights} night(s) at S${rate}, plus S${extra} minibar. How much do I owe?"`
		local totals = Rules.Shuffle(rng, { correct, correct + rate, math.max(20, correct - 10) })
		for _, v in totals do
			table.insert(guest.choices, {
				text = `Charge S${v}`,
				grade = if v == correct then "best" else "bad",
				why = if v == correct then nil else Content.RoutineCoaching.checkout,
			})
		end
	elseif kind == "route" then
		local route = pick(rng, Content.Routes)
		guest.tag = "Request"
		guest.request = `"{route.q}"`
		for _, dept in Rules.Shuffle(rng, route.opts) do
			table.insert(guest.choices, {
				text = `Transfer to {dept}`,
				grade = if dept == route.right then "best" else "bad",
				why = if dept == route.right then nil else Content.RoutineCoaching.route,
			})
		end
	else
		local case = table.remove(deck) or pick(rng, Content.Cases)
		guest.case = case
		guest.tag = case.tag
		guest.request = case.say
		for _, o in Rules.Shuffle(rng, case.opts) do
			table.insert(guest.choices, { text = o.t, grade = o.q, why = o.why })
		end
	end
	return guest
end

-- Which desk station serves each guest kind (GDD §5 desk layout).
Rules.StationFor = {
	checkin = "KeyRack",
	checkout = "Folio",
	route = "Phone",
	recovery = "Guest",
} :: { [Kind]: string }

local function bandGrade(value: number, bands: { number }): string
	for i, cutoff in bands do
		if value >= cutoff then
			return LETTERS[i]
		end
	end
	return "D"
end

function Rules.SpeedGrade(avg: number): string
	for i, limit in SPEED_LIMITS do
		if avg < limit then
			return LETTERS[i]
		end
	end
	return "D"
end

export type DayStats = {
	served: number, -- resolved cases including timeouts
	best: number,
	handleTimes: { number }, -- seconds from reaching the counter to resolution
	satisfaction: number,
}

export type DaySheet = {
	satGrade: string,
	serviceGrade: string,
	speedGrade: string, -- "–" when nobody was served
	servicePct: number,
	avgSeconds: number,
	goodDay: boolean,
}

function Rules.DaySheet(s: DayStats): DaySheet
	local avg = 0
	if #s.handleTimes > 0 then
		local sum = 0
		for _, t in s.handleTimes do
			sum += t
		end
		avg = sum / #s.handleTimes
	end
	local servicePct = if s.served > 0 then Rules.Round(s.best / s.served * 100) else 0
	local satGrade = bandGrade(s.satisfaction, SAT_BANDS)
	local serviceGrade = bandGrade(servicePct, SERVICE_BANDS)
	local good = string.find("SAB", satGrade, 1, true) ~= nil and string.find("SAB", serviceGrade, 1, true) ~= nil
	return {
		satGrade = satGrade,
		serviceGrade = serviceGrade,
		speedGrade = if s.served > 0 then Rules.SpeedGrade(avg) else "–",
		servicePct = servicePct,
		avgSeconds = avg,
		goodDay = good,
	}
end

-- Front Desk settlement (GDD §2): greater of 50 and total points plus rounded half of final satisfaction.
function Rules.Payout(totalPoints: number, finalSatisfaction: number): number
	return math.max(50, totalPoints + Rules.Round(finalSatisfaction / 2))
end

return Rules
