local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local Utils = require(Package.Utils)
local peek = Fusion.peek
local LootboxRewards = require(game:GetService("ReplicatedStorage").Shared.LootboxRewards)

local function canReceiveRewards(lootboxAsset: string): (boolean, { string })
    local Dependencies = require(Package.Dependencies)
    local lootboxInfo = Dependencies.Information:GetAsset(lootboxAsset)
    local playerData = peek(Dependencies.PlayerData)
    local unreceivableAssets, typeSizes = {}, {}

    if not lootboxInfo then
        return false, unreceivableAssets
    end

    local rewardPlan = LootboxRewards.CreatePlan(lootboxInfo.Rewards)
    if not rewardPlan then
        return false, unreceivableAssets
    end
    local lootboxData = playerData.LootboxData or {}
    local dailyData = lootboxData[lootboxAsset] and lootboxData[lootboxAsset].Daily
    local resetKey = LootboxRewards.GetResetKey(workspace:GetServerTimeNow())
    local rewards = LootboxRewards.GetRewards(rewardPlan, dailyData, resetKey)

    for _, rewardEntry in rewards do
        if rewardEntry.IsSpecial then
            continue
        end

        local assetName = rewardEntry.Asset
        local assetInfo = Dependencies.Information:GetAsset(assetName)
        if table.find(unreceivableAssets, assetInfo.DisplayName) then
            continue
        end

        local amount = rewardEntry.Amount or 1
        local dataKey = Dependencies.Information:GetAssetInventoryKey(assetName)

        if Dependencies.Information:IsAssetStackable(assetName) then
            if not assetInfo.InventoryLimit then
                continue
            end

            local assetData = playerData[dataKey][assetName]
            local ownedAmount = assetData and assetData.Amount or 0

            if ownedAmount + amount > assetInfo.InventoryLimit then
                table.insert(unreceivableAssets, assetInfo.DisplayName)
            end
        else
            local assetType = Dependencies.Information:GetAssetType(assetName)
            local limitInfo = Dependencies.Information:GetInventoryLimitInfo(assetType)
            if limitInfo.CanBypassLimit or not limitInfo.Limit then
                continue
            end

            local inventoryExpansions = playerData.InventoryExpansions[assetType] or 0
            local currentLimit = limitInfo.Limit + inventoryExpansions

            if not typeSizes[assetType] then
                typeSizes[assetType] = Utils.Table.Count(playerData[dataKey])
            end
            if typeSizes[assetType] + amount > currentLimit then
                table.insert(unreceivableAssets, assetInfo.DisplayName)
            end
        end
    end
    return #unreceivableAssets == 0, unreceivableAssets
end

return canReceiveRewards
