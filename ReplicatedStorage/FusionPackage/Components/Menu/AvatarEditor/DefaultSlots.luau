local Package = script:FindFirstAncestor("FusionPackage")

local Images = require(Package.Images)

export type Definition = {
    Id: string,
    Label: string,
    AssetType: string,
    Description: string?,
    Icon: string?,
    DataKey: string,
    CosmeticType: string?,
    AccessorySubType: string?,
    EmoteIndex: number?,
    MountIndex: number?,
    Category: string
}

-- Slots describe the existing server contracts. New cosmetic families can append a
-- definition and provide their own inventory/action adapter without editing Root.
return function(information): { Definition }
    local slots = {
        {
            Id = "Model",
            Label = "Model",
            AssetType = "Unit",
            Category = "Unit Cosmetics",
            DataKey = "UnitData",
            CosmeticType = "Model",
            Description = "Wear the model cosmetic from one of your units.",
            Icon = Images.Icons_26px.Person
        },
        {
            Id = "Aura",
            Label = "Aura",
            AssetType = "Unit",
            Category = "Unit Cosmetics",
            DataKey = "UnitData",
            CosmeticType = "VFX",
            Description = "Use a unit's cosmetic effects around your avatar.",
            Icon = Images.Icons_26px.Sparkles
        },
        {
            Id = "Animation",
            Label = "Animation",
            AssetType = "Unit",
            Category = "Unit Cosmetics",
            DataKey = "UnitData",
            CosmeticType = "Animation",
            Description = "Use a unit's available idle and movement animations.",
            Icon = Images.Icons_26px.Person
        }
    }

    -- Accessory slots follow the native SubType replacement rule.
    local accessoryTypes = {}
    for _, assetInfo in information:GetAssetsByType("Accessory") or {} do
        if assetInfo.SubType then
            accessoryTypes[assetInfo.SubType] = true
        end
    end
    local orderedTypes = {}
    for subType in accessoryTypes do
        table.insert(orderedTypes, subType)
    end
    table.sort(orderedTypes)

    for _, subType in orderedTypes do
        table.insert(slots, {
            Id = `Accessories:{subType}`,
            Label = subType,
            AssetType = "Accessory",
            Category = "Player Cosmetics",
            DataKey = "AccessoryData",
            AccessorySubType = subType,
            Description = `Choose a {string.lower(subType)} accessory for your avatar.`,
            Icon = Images.Icons_26px.Hat
        })
    end

    table.insert(slots, {
        Id = "Title",
        Label = "Title",
        AssetType = "Title",
        Category = "Player Cosmetics",
        DataKey = "TitleData",
        Description = "Choose the title displayed with your player name.",
        Icon = Images.Icons_26px.Star
    })

    -- The current server validates four emote-wheel positions.
    for index = 1, 4 do
        table.insert(slots, {
            Id = `Emote{index}`,
            Label = `Emote {index}`,
            AssetType = "Emote",
            Category = "Emotes",
            DataKey = "EmoteData",
            EmoteIndex = index,
            Description = `Choose the emote in wheel position {index}.`,
            Icon = Images.Icons_26px.Sparkles
        })
    end

    -- Mounts use the same four positions as the native mount wheel.
    for index = 1, 4 do
        table.insert(slots, {
            Id = `Mount{index}`,
            Label = `Mount {index}`,
            Category = "Mounts",
            AssetType = "Mount",
            DataKey = "MountData",
            MountIndex = index,
            Description = `Preview a mount, then equip it in wheel position {index}.`
        })
    end

    return slots
end
