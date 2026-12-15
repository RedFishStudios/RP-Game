--!strict
-- Gold, completion stamps, the Grand Slam, personal bests and cosmetics (docs/GDD.md §2, §7).
-- Server-only: clients never send amounts. Backed by Store profiles; mirrored to clients as Player attributes
-- (Gold, Stamp_<Job>, SlamClaimed, Best_<key>, Owned_<item>, Equipped_<slot>) and leaderstats.Gold.

local Store = require(script.Parent.Store)

local Economy = {}

Economy.Jobs = { "Kitchen", "FrontDesk", "Revenue" }
Economy.SLAM_BONUS = 500

local changed = Instance.new("BindableEvent")
Economy.Changed = changed.Event -- (player) after any profile change

local function mirror(player: Player)
	local p = Store.Get(player)
	if not p or not player.Parent then
		return
	end
	player:SetAttribute("Gold", p.gold)
	player:SetAttribute("SlamClaimed", p.slam)
	for _, job in Economy.Jobs do
		player:SetAttribute("Stamp_" .. job, p.stamps[job] == true)
	end
	for key, score in p.bests do
		player:SetAttribute("Best_" .. key, score)
	end
	for item in p.owned do
		player:SetAttribute("Owned_" .. item, true)
	end
	for _, slot in { "Hat", "Tag" } do
		player:SetAttribute("Equipped_" .. slot, p.equipped[slot])
	end
	local stats = player:FindFirstChild("leaderstats")
	local gold = stats and stats:FindFirstChild("Gold") :: IntValue?
	if gold then
		gold.Value = p.gold
	end
	changed:Fire(player)
end

function Economy.Setup(player: Player)
	player:SetAttribute("Gold", 0)
	player:SetAttribute("SaveStatus", "loading")
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local gold = Instance.new("IntValue")
	gold.Name = "Gold"
	gold.Parent = stats
	stats.Parent = player
	task.spawn(function()
		Store.Load(player)
		mirror(player)
	end)
end

function Economy.Gold(player: Player): number
	local p = Store.Get(player)
	return if p then p.gold else 0
end

function Economy.CanSpend(player: Player): (boolean, string?)
	local status = player:GetAttribute("SaveStatus")
	if not Store.Available(player) or status == "unavailable" then
		return false, "Saving is unavailable right now, so purchases are paused."
	end
	if status == "pending" or status == "loading" then
		return false, "Your last save is still pending. Try again in a moment."
	end
	return true, nil
end

export type Settlement = { amount: number, slam: number, balance: number, duplicate: boolean, best: boolean }
export type Record = { key: string, score: number }

-- Pays a finished shift once per receipt; records the job stamp, the Grand Slam and a personal best in the same
-- update, then saves.
function Economy.Settle(player: Player, job: string, amount: number, receipt: string, record: Record?): Settlement
	local p = Store.Get(player)
	if not p then
		return { amount = 0, slam = 0, balance = 0, duplicate = true, best = false }
	end
	if not Store.Claim(player, receipt) then
		return { amount = 0, slam = 0, balance = p.gold, duplicate = true, best = false }
	end
	assert(table.find(Economy.Jobs, job), `Unknown job {job}`)
	amount = math.max(0, math.floor(amount + 0.5))

	p.stamps[job] = true
	local slam = 0
	if not p.slam then
		local all = true
		for _, j in Economy.Jobs do
			if not p.stamps[j] then
				all = false
			end
		end
		if all then
			slam = Economy.SLAM_BONUS
			p.slam = true
		end
	end
	p.gold += amount + slam
	local best = false
	if record and record.score > (p.bests[record.key] or -math.huge) then
		p.bests[record.key] = record.score
		best = true
	end
	mirror(player)
	task.spawn(Store.Save, player)
	return { amount = amount, slam = slam, balance = p.gold, duplicate = false, best = best }
end

-- Spends Gold on a cosmetic. Returns (ok, message).
function Economy.Buy(player: Player, item: string, price: number): (boolean, string)
	local p = Store.Get(player)
	if not p then
		return false, "Still loading your profile."
	end
	if p.owned[item] then
		return false, "You already own this — equip it at its stand."
	end
	local can, why = Economy.CanSpend(player)
	if not can then
		return false, why or ""
	end
	if p.gold < price then
		return false, `You need {price - p.gold} more Gold.`
	end
	p.gold -= price
	p.owned[item] = true
	mirror(player)
	task.spawn(Store.Save, player)
	return true, "Purchased!"
end

function Economy.Equip(player: Player, slot: string, item: string?): boolean
	local p = Store.Get(player)
	if not p or (item and not p.owned[item]) then
		return false
	end
	(p.equipped :: any)[slot] = item
	mirror(player)
	task.spawn(Store.Save, player)
	return true
end

function Economy.Equipped(player: Player, slot: string): string?
	local p = Store.Get(player)
	return p and p.equipped[slot]
end

return Economy
