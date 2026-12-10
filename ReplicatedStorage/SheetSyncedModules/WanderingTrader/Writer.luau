local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModuleScript =
    Shared:WaitForChild("Information"):WaitForChild("Events"):WaitForChild("WanderingTrader"):WaitForChild("Tuning")
local Tuning = require(ModuleScript) :: any
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes")) :: any
local isClient = RunService:IsClient()

return function(info)
    Tuning.Set(info)

    if script.Parent:GetAttribute("LogChanges") then
        print("LiveSyncLog: Changes where made to WanderingTrader")
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = info
        })
    end

    return true
end
