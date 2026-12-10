local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModuleScript = Shared:WaitForChild("Information"):WaitForChild("Shops")
local Shops = require(ModuleScript)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local isClient = RunService:IsClient()

return function(info)
    for shopKey, subShops in info do
        Shops[shopKey] = subShops
    end

    if script.Parent:GetAttribute("LogChanges") then
        print("LiveSyncLog: Changes where made to StageDrops")
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = info
        })
    end

    return true
end
