local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = Shared:WaitForChild("Information")
local Traits = Information:WaitForChild("Traits")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local isServer = RunService:IsServer()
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

    for traitName, newInfo in info do
        local module = Traits:FindFirstChild(traitName)
        if not module then
            if isServer then
                module = Traits:GetChildren()[1]:Clone()
                module.Name = traitName
                module.Parent = Traits
            else
                continue
            end
        end

        local success, result = pcall(require, module)
        if success then
            local changed = deepSync(result, newInfo)
            if changed then
                hasChanged = true
                changedDict[module] = result
                table.insert(changedArray, module.Name)
            end
        end
    end

    if script.Parent:GetAttribute("LogChanges") then
        local changedString = table.concat(changedArray, ", ")
        print("LiveSyncLog: Changes where made to", changedString)
    end

    if isClient and hasChanged then
        Nodes.SHEET_SYNCED_CHANGES:FireSelf(changedDict)
    end

    return hasChanged
end
