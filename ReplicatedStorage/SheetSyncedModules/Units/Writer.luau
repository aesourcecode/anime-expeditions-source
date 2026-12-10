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
        -- Indexes adjusted on server because remotes don't allow broken arrays (upgrade 0
        -- was being lost)
        local upgradeInfo = newInfo.UpgradeInfo
        local upgradeCount = #upgradeInfo
        local unshiftedUpgradeInfo = table.clone(upgradeInfo)

        for upgrade = 1, upgradeCount do
            upgradeInfo[upgrade - 1] = upgradeInfo[upgrade]
        end
        upgradeInfo[upgradeCount] = nil

        local changed = Information:SyncAssetInfo(assetName, "Unit", newInfo)
        if changed then
            hasChanged = true
            table.insert(changedArray, assetName)
        end

        newInfo.UpgradeInfo = unshiftedUpgradeInfo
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
