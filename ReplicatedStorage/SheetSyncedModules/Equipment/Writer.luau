local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Information = require(Shared:WaitForChild("Information"))

local isClient = RunService:IsClient()

local function getRandomizedStats(equipmentInfo): boolean
    local equipmentStats = equipmentInfo.Stats or {}
    local output = {}

    for index, statInfo in equipmentStats do
        for statIndex, values in statInfo.Values do
            if type(values) ~= "table" then
                continue
            end
            if values.Min ~= values.Max then
                output[index] = true
            end
        end
    end
    return output
end

local function hasRandomizedStats(equipmentInfo): boolean
    return next(equipmentInfo.RandomizedStats) ~= nil
end

local function addExtraInfo(equipmentInfo)
    equipmentInfo.RandomizedStats = getRandomizedStats(equipmentInfo)
    equipmentInfo.HasRandomizedStats = hasRandomizedStats(equipmentInfo)
    return equipmentInfo
end

return function(info)
    local hasChanged = false
    local changedDict = {}
    local changedArray = {}

    for assetName, newInfo in info do
        local changed, assetInfo = Information:SyncAssetInfo(assetName, "Equipment", newInfo)
        if changed then
            hasChanged = true
            table.insert(changedArray, assetName)
        end
    end

    if script.Parent:GetAttribute("LogChanges") then
        local changedString = table.concat(changedArray, ", ")
        print("LiveSyncLog: Changes where made to", changedString)
        warn(info)
    end

    if isClient and hasChanged then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf(changedDict)
    end

    return hasChanged
end
