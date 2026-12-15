--!strict
-- Pure rules for The Pass · H308 (docs/GDD.md §4 "Timing and teamwork", §2 settlement). No Instances here,
-- so the numbers can be checked on their own.

local Kitchen = {}

Kitchen.SHIFT_SECONDS = 150
Kitchen.FIRST_FOLLOWUP = 1.6
Kitchen.BASE_INTERVAL = 6.8
Kitchen.INTERVAL_STEP = 0.14
Kitchen.INTERVAL_FLOOR = 3.4
Kitchen.MAX_OPEN = 5 -- ordinary spawns pause at this many open tickets (VIPs included)
Kitchen.VIP_TIMES = { 38, 90 }
Kitchen.VIP_ANNOUNCE = 3.5
Kitchen.VIP_PATIENCE = 38
Kitchen.WASTE = 5
Kitchen.BURN_CLEAR = 3
Kitchen.EXPIRY = 6
Kitchen.SHELF_SLOTS = 8

local CREW_FACTOR = { 1.25, 1.00, 0.86, 0.75 }

-- Nearest integer, halves up (GDD §2).
function Kitchen.Round(x: number): number
	return math.floor(x + 0.5)
end

-- Seconds until the next ordinary ticket. `attempts` counts tickets already resolved or spawned after the first.
function Kitchen.Interval(attempts: number, cooks: number): number
	local base = math.max(Kitchen.INTERVAL_FLOOR, Kitchen.BASE_INTERVAL - Kitchen.INTERVAL_STEP * attempts)
	return base * CREW_FACTOR[math.clamp(cooks, 1, 4)]
end

-- Original patience: 15 + 4.5 per ingredient, plus 8 for station travel. VIPs get 38.
function Kitchen.Patience(ingredients: number, vip: boolean): number
	if vip then
		return Kitchen.VIP_PATIENCE
	end
	return 15 + 4.5 * ingredients + 8
end

-- Points for a served ticket. speed = remaining / initial patience; streak = successes before this one.
function Kitchen.Points(speed: number, streak: number, vip: boolean): number
	local base, scale = 12, 10
	if vip then
		base, scale = 60, 40
	end
	return base + Kitchen.Round(scale * math.clamp(speed, 0, 1)) + 2 * math.min(streak, 5)
end

-- Gold per active finisher.
function Kitchen.Payout(score: number, vipWalked: boolean): number
	if vipWalked then
		return math.max(20, Kitchen.Round(0.4 * score))
	end
	return math.max(40, score)
end

return Kitchen
