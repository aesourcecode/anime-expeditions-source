local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModuleScript = Shared:WaitForChild("Information"):WaitForChild("Abilities")
local Abilities = require(ModuleScript)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local _isServer = RunService:IsServer()
local isClient = RunService:IsClient()

return function(info)
    Abilities.Abilities = info

    if script.Parent:GetAttribute("LogChanges") then
        print("LiveSyncLog: Changes where made to Passives")
        warn(info)
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = Abilities
        })
    end

    return true
end
