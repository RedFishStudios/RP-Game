--!strict
-- Gold, completion stamps and the Grand Slam (docs/GDD.md §2). Server-only: clients never send amounts.
-- Milestone 1 keeps this in memory; DataStore persistence by UserId arrives in milestone 2.
-- Replicated to clients as Player attributes (Gold, Stamp_<Job>, SlamClaimed) and leaderstats.Gold.

local Players = game:GetService("Players")

local Economy = {}

Economy.Jobs = { "Kitchen", "FrontDesk", "Revenue" }
Economy.SLAM_BONUS = 500

local receipts: { [Player]: { [string]: boolean } } = {}

function Economy.Setup(player: Player)
	receipts[player] = {}
	player:SetAttribute("Gold", 0)
	player:SetAttribute("SlamClaimed", false)
	for _, job in Economy.Jobs do
		player:SetAttribute("Stamp_" .. job, false)
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local gold = Instance.new("IntValue")
	gold.Name = "Gold"
	gold.Parent = stats
	stats.Parent = player
end

function Economy.Gold(player: Player): number
	return (player:GetAttribute("Gold") :: number?) or 0
end

local function setGold(player: Player, value: number)
	player:SetAttribute("Gold", value)
	local stats = player:FindFirstChild("leaderstats")
	local gold = stats and stats:FindFirstChild("Gold") :: IntValue?
	if gold then
		gold.Value = value
	end
end

export type Settlement = { amount: number, slam: number, balance: number, duplicate: boolean }

-- Pays a finished shift once per receipt id; records the job stamp and the Grand Slam in the same update.
function Economy.Settle(player: Player, job: string, amount: number, receiptId: string): Settlement
	local seen = receipts[player]
	if not seen then
		return { amount = 0, slam = 0, balance = 0, duplicate = true }
	end
	if seen[receiptId] then
		return { amount = 0, slam = 0, balance = Economy.Gold(player), duplicate = true }
	end
	seen[receiptId] = true
	assert(table.find(Economy.Jobs, job), `Unknown job {job}`)
	amount = math.max(0, math.floor(amount))

	player:SetAttribute("Stamp_" .. job, true)
	local slam = 0
	if not player:GetAttribute("SlamClaimed") then
		local all = true
		for _, j in Economy.Jobs do
			if not player:GetAttribute("Stamp_" .. j) then
				all = false
			end
		end
		if all then
			slam = Economy.SLAM_BONUS
			player:SetAttribute("SlamClaimed", true)
		end
	end
	local balance = Economy.Gold(player) + amount + slam
	setGold(player, balance)
	return { amount = amount, slam = slam, balance = balance, duplicate = false }
end

Players.PlayerRemoving:Connect(function(player)
	receipts[player] = nil
end)

return Economy
