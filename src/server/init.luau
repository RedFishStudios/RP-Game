--@script
--!strict
-- Server entry point. Lync: --@script makes ServerScriptService.Server a server Script; the files
-- next to this one become its child ModuleScripts.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))

print(`[{Config.GameName}] server started`)
