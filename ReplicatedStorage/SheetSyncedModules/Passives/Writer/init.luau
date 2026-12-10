local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModuleScript = Shared:WaitForChild("Information"):WaitForChild("Passives")
local Passives = require(ModuleScript)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local _isServer = RunService:IsServer()
local isClient = RunService:IsClient()

return function(info)
    local merged = Passives.Passives
    for key, value in info do
        merged[key] = value
    end
    Passives.Passives = merged

    if script.Parent:GetAttribute("LogChanges") then
        print("LiveSyncLog: Changes where made to Passives")
        warn(info)
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = Passives
        })
    end

    return true
end
