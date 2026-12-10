local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local DefaultSlots = require(Package.Components.Menu.AvatarEditor.DefaultSlots)

local Fixtures = {}

local ASSET_TYPES = { "Unit", "Accessory", "Title", "Emote", "Mount" }

local function sortedAssets(information, assetType: string)
    local typeInfo = information.AssetTypes[assetType] or {}
    local assets = {}
    for asset, info in typeInfo.Info or {} do
        if type(asset) == "string" and type(info) == "table" and not info.Hidden then
            table.insert(assets, asset)
        end
    end
    table.sort(assets, function(left, right)
        local leftName = typeInfo.Info[left].DisplayName or left
        local rightName = typeInfo.Info[right].DisplayName or right
        if leftName == rightName then
            return left < right
        end
        return leftName < rightName
    end)
    return assets
end

function Fixtures.Create(information, scenario: string?)
    local slots = DefaultSlots(information)
    local inventory = {}
    local equipped = {}
    local orderedIds = {}

    if scenario ~= "Empty" then
        for _, assetType in ASSET_TYPES do
            for _, asset in sortedAssets(information, assetType) do
                local info = information.AssetTypes[assetType].Info[asset]
                local slotIds = {}
                for _, slot in slots do
                    local matches = slot.AssetType == assetType
                    if assetType == "Unit" then
                        matches = matches and information:IsCosmeticAvaliable(asset)
                    elseif assetType == "Accessory" then
                        matches = matches and slot.AccessorySubType == info.SubType
                    end
                    if matches then
                        slotIds[slot.Id] = true
                    end
                end

                if next(slotIds) then
                    local itemId = `{assetType}:Preview:{asset}`
                    inventory[itemId] = {
                        Asset = asset,
                        AssetType = assetType,
                        NativeId = `Preview:{asset}`,
                        Amount = 1,
                        Level = 1,
                        EXP = 0,
                        DisplayName = info.DisplayName or asset,
                        Description = info.Description,
                        RarityOrder = Constants.OrderedRarities[info.Rarity] or 0,
                        SlotIds = slotIds
                    }
                    if assetType == "Title" then
                        inventory[itemId].TitleText = info.TitleText or info.DisplayName
                    end
                    table.insert(orderedIds, itemId)
                end
            end
        end

        local usedEmotes = {}
        for _, slot in slots do
            -- Start with a readable silhouette. Accessories stay available in the grid,
            -- but large wings and headpieces are deliberately unequipped.
            if slot.AssetType == "Accessory" or slot.AssetType == "Mount" then
                continue
            end
            for _, itemId in orderedIds do
                local item = inventory[itemId]
                if item.SlotIds[slot.Id] and not usedEmotes[itemId] then
                    equipped[slot.Id] = itemId
                    if slot.AssetType == "Emote" then
                        usedEmotes[itemId] = true
                    end
                    break
                end
            end
        end

        -- These are verified live assets: Reaper (Released) has tagged sword cosmetics,
        -- and Carrot (Unleashed) supplies its authored aura/idle.
        local featuredAssets = {
            Model = "IchigoEVO",
            Aura = "GokuSS1EVO",
            Animation = "GokuSS1EVO"
        }
        for slotId, asset in featuredAssets do
            local itemId = `Unit:Preview:{asset}`
            local item = inventory[itemId]
            if item and item.SlotIds[slotId] then
                equipped[slotId] = itemId
            end
        end
    end

    if scenario == "Long Content" then
        for _, slot in slots do
            if slot.Id == "Model" then
                slot.Description =
                    "Choose the unit model that appears on your avatar. The equipped aura and accessories remain independently selectable."
            end
        end
    end

    return {
        Slots = slots,
        Inventory = inventory,
        Equipped = equipped,
        PlayerName = if scenario == "Long Content" then "ExpeditionAdventurerPreview" else "Expedition Player",
        Scenario = scenario or "Default"
    }
end

return Fixtures
