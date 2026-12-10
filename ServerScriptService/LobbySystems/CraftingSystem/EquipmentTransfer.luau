local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local EquipmentRollTransfer = require(ReplicatedStorage.Shared.EquipmentRollTransfer)

local EquipmentTransfer = {}
local pending = setmetatable({}, { __mode = "k" })

local function isConsumable(data)
    return data and not data.Equipped and not data.Favorited and not data.Locked and not data.ForceLocked
end

local function createPlan(playerClass, resultAsset: string, recipe, sourceId: string)
    local transfer = recipe.EquipmentTransfer
    assert(type(transfer) == "table" and type(transfer.SourceAsset) == "string", "Invalid equipment transfer recipe")
    assert(type(sourceId) == "string" and #sourceId <= 128, "Select equipment to inherit its rolls")
    assert((recipe.Amount or 1) == 1, "Equipment transfers must produce one item")
    assert(Information:GetAssetType(resultAsset) == "Equipment", "Equipment transfer result must be equipment")
    local resultInfo = Information.Equipment:GetInfo(resultAsset)
    assert(
        resultInfo and not resultInfo.Unobtainable and not resultInfo.PendingBalancing,
        "This equipment is not available yet"
    )
    assert(type(resultInfo.Stats) == "table" and #resultInfo.Stats > 0, "This equipment's stats are not configured yet")

    local sourceData = playerClass:GetEquipmentData(sourceId)
    assert(isConsumable(sourceData), "Unequip and unlock the selected equipment, and remove it from favorites")
    assert(sourceData.Asset == transfer.SourceAsset, "Selected equipment does not match this recipe")

    local removals = {}
    local seenAssets = {}
    local hasSourceRequirement = false
    local removedEquipmentCount = 0
    local removedResultCount = 0

    for _, requirement in recipe.Requirements do
        local asset = requirement.Asset
        assert(not seenAssets[asset], "Equipment transfer recipes must combine duplicate ingredient rows")
        seenAssets[asset] = true
        local amount = requirement.Amount or 1
        assert(
            type(amount) == "number" and amount > 0 and amount % 1 == 0,
            "Invalid equipment transfer ingredient amount"
        )
        local assetType = Information:GetAssetType(asset)
        assert(assetType == "Equipment" or assetType == "Item", "Unsupported equipment transfer ingredient")
        local toRemove

        if asset == transfer.SourceAsset then
            assert(
                amount == 1 and playerClass:HasRequiredData(sourceData, requirement.RequiredData),
                "Invalid roll source requirement"
            )
            hasSourceRequirement = true
            toRemove = { { Type = "Equipment", ID = sourceId, Amount = 1 } }
        elseif assetType == "Equipment" then
            local candidates = {}
            for id, data in playerClass:GetPlayerEquipmentData() do
                if
                    data.Asset == asset
                    and isConsumable(data)
                    and playerClass:HasRequiredData(data, requirement.RequiredData)
                then
                    table.insert(candidates, id)
                end
            end
            table.sort(candidates)
            assert(#candidates >= amount, "Missing unequipped, unlocked ingredients")
            toRemove = {}
            for index = 1, amount do
                table.insert(toRemove, { Type = "Equipment", ID = candidates[index], Amount = 1 })
            end
        else
            toRemove = playerClass:GetRequirementRemovals(requirement, 1)
            assert(type(toRemove) == "table", "Missing recipe ingredients")
        end

        local inventoryKey = Information:GetAssetInventoryKey(asset)
        for _, removal in toRemove do
            local data = playerClass:Get({ inventoryKey, removal.ID })
            assert(data, "A recipe ingredient is no longer available")
            removal.InventoryKey = inventoryKey
            removal.Before = TableUtils.Copy(data, true)
            table.insert(removals, removal)
            if removal.Type == "Equipment" then
                removedEquipmentCount += 1
                if asset == resultAsset then
                    removedResultCount += 1
                end
            end
        end
    end
    assert(hasSourceRequirement, "Roll source must be consumed by the recipe")
    assert(
        playerClass:GetInventoryAmount("Equipment") - removedEquipmentCount + 1
            <= playerClass:GetInventoryLimit("Equipment"),
        "Equipment inventory limit reached"
    )
    assert(
        playerClass:GetAssetAmount(resultAsset) - removedResultCount + 1
            <= Information:GetAssetInventoryLimit(resultAsset),
        "Equipment limit reached"
    )

    -- Generate and validate every result roll before consuming anything.
    local resultData = playerClass:GetEquipmentDataTemplate(resultAsset, resultInfo)
    resultData.Stats = EquipmentRollTransfer.Apply(resultData.Stats, sourceData.Stats or {})
    return removals, resultData
end

function EquipmentTransfer.Craft(playerClass, resultAsset: string, recipe, sourceId: string)
    if pending[playerClass] then
        return nil, "An equipment craft is already in progress"
    end
    pending[playerClass] = true

    local result = table.pack(pcall(function()
        local removals, resultData = createPlan(playerClass, resultAsset, recipe, sourceId)
        local existingEquipmentIds = {}
        for id in playerClass:GetPlayerEquipmentData() do
            existingEquipmentIds[id] = true
        end
        local grantedId
        local committed = table.pack(pcall(function()
            for _, removal in removals do
                playerClass:RemoveAsset(removal.Type, removal.ID, removal.Amount, { SourceType = "Crafting" })
            end
            -- Capacity and availability were checked against the post-consumption
            -- inventory.
            grantedId = playerClass:AddEquipment(resultAsset, nil, resultData)
            assert(grantedId, "Could not grant crafted equipment")
        end))

        if not committed[1] then
            -- AddEquipment may write the item before a quest/index hook throws. The
            -- synchronous commit owns any newly created result IDs, even when
            -- AddEquipment never returns their ID to this caller.
            local rollbackIds = {}
            for id, data in playerClass:GetPlayerEquipmentData() do
                if not existingEquipmentIds[id] and data.Asset == resultAsset then
                    table.insert(rollbackIds, id)
                end
            end
            for _, id in rollbackIds do
                playerClass:RemoveEquipment(id)
            end
            for _, removal in removals do
                playerClass:Set({ removal.InventoryKey, removal.ID }, removal.Before)
            end
            error(committed[2], 0)
        end
        return { grantedId }
    end))
    pending[playerClass] = nil
    if not result[1] then
        local message = tostring(result[2])
        return nil, message:match(":%d+: (.*)$") or message
    end
    return result[2]
end

return EquipmentTransfer
