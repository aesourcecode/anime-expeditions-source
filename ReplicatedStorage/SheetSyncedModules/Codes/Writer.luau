local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModuleScript = Shared:WaitForChild("Information"):WaitForChild("Codes")
local Codes = require(ModuleScript)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local isClient = RunService:IsClient()
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))

return function(info)
    local newInfo = TableUtils.Merge(Codes.Codes, info)
    Codes.Codes = newInfo

    if script.Parent:GetAttribute("LogChanges") then
        print("LiveSyncLog: Changes where made to Codes")
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = Codes
        })
    end

    return true
end
