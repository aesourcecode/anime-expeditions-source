local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Information = require(Shared:WaitForChild("Information"))

local isClient = RunService:IsClient()

return function(info)
    local hasChanged = false
    local changedDict = {}
    local changedArray = {}

    for assetName, newInfo in info do
        local changed = Information:SyncAssetInfo(assetName, "Item", newInfo)
        if changed then
            hasChanged = true
            table.insert(changedArray, assetName)
        end
    end

    -- print(changedDict)

    if script.Parent:GetAttribute("LogChanges") then
        local changedString = table.concat(changedArray, ", ")
        print("LiveSyncLog: Changes where made to", changedString)
    end

    if isClient and hasChanged then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf(changedDict)
    end

    return hasChanged
end
