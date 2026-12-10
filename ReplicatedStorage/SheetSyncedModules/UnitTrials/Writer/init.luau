local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ModuleScript = Shared:WaitForChild("Information"):WaitForChild("UnitTrials")
local UnitTrials = require(ModuleScript)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local _isServer = RunService:IsServer()
local isClient = RunService:IsClient()

local function deepSync(info: {}, newInfo: {})
    local hasChanged = false

    for index, newValue in newInfo do
        local oldValue = info[index]
        local oldType = type(oldValue)
        local newType = type(newValue)

        if oldType == "table" and oldType == newType then
            local changed = deepSync(oldValue, newValue)
            if changed then
                hasChanged = true
            end
        elseif oldValue ~= newValue then
            info[index] = newValue
            hasChanged = true
        end
    end
    return hasChanged
end

return function(info)
    UnitTrials.Info = UnitTrials:MergeDefinitions(info)

    if script.Parent:GetAttribute("LogChanges") then
        print("LiveSyncLog: Changes where made to UnitTrials")
        warn(info)
    end

    if isClient then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = UnitTrials
        })
    end

    return true
end
