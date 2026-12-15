--!strict
-- Registry of playable jobs, so the lobby can start any of them without knowing how each works.

export type Job = {
	maxPlayers: number,
	-- Reserves a free room copy and starts a round for exactly these players. False if every copy is busy.
	start: (players: { Player }) -> boolean,
	-- True while the player is inside a round of this job.
	inRound: (player: Player) -> boolean,
}

local Jobs = {}

local registry: { [string]: Job } = {}
local released = Instance.new("BindableEvent")

-- Fires (jobName) whenever a room copy of that job becomes free.
Jobs.Released = released.Event

function Jobs.Register(name: string, job: Job)
	registry[name] = job
end

function Jobs.Get(name: string): Job?
	return registry[name]
end

function Jobs.InAnyRound(player: Player): boolean
	for _, job in registry do
		if job.inRound(player) then
			return true
		end
	end
	return false
end

function Jobs.NotifyReleased(name: string)
	released:Fire(name)
end

return Jobs
