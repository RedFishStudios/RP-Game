--@localscript
--!strict
-- Client entry point. Lync: --@localscript makes StarterPlayerScripts.Client a LocalScript; the
-- files next to this one become its child ModuleScripts.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

print(`[{Config.GameName}] client started`)
