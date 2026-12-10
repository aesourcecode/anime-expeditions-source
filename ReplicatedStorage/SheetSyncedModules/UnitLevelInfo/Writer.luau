local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = Shared:WaitForChild("Information")
local ModuleScript = Information:WaitForChild("UnitLevelInfo")
local UnitLevelInfo = require(ModuleScript)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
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
    local hasChanged = false
    local changedDict = {}
    local changedArray = {}

    local changed = deepSync(UnitLevelInfo.LevelInfo, info)
    if changed then
        hasChanged = true
        UnitLevelInfo.LevelInfo = info
        UnitLevelInfo.MaxLevel = #info
        table.insert(changedArray, `Level info`)
    end

    if script.Parent:GetAttribute("LogChanges") then
        local changedString = table.concat(changedArray, ", ")
        print("LiveSyncLog: Changes where made to", changedString)
    end

    if isClient and hasChanged then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf({
            [ModuleScript] = UnitLevelInfo
        })
    end

    return hasChanged
end
