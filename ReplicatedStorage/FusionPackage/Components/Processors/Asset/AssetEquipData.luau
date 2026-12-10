local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")

export type Properties = {
    Type: Fusion.UsedAs<string>,
    SubType: Fusion.UsedAs<string>,
    ID: Fusion.UsedAs<string>?,
    Asset: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<{}>?,
    Equipped: Fusion.UsedAs<boolean>?,
    PlayerData: Fusion.UsedAs<{}>?
}

local handlers = {
    Unit = function(scope: Fusion.Scope, props: Properties)
        local hotbarSlots = scope:KeyOf(Dependencies.HotbarState, "Slots")
        local slotIndex = scope:Computed(function(use, scope: typeof(scope))
            local hotbarSlots = use(hotbarSlots) or {}
            local assetName = use(props.Asset) or ""
            local assetId = use(props.ID) or ""

            for slotIndex, slotData in hotbarSlots do
                if slotData.ID == assetId or slotData.Asset == assetName then
                    return slotIndex
                end
            end
        end)

        return {
            Equipped = scope:IsValid(slotIndex),
            EquippedData = scope:KeyOf(hotbarSlots, slotIndex),
            EquippedIndex = slotIndex
        }
    end,
    Mount = function(scope: Fusion.Scope, props: Properties)
        local equippedMounts = scope:KeyOf(props.PlayerData, "EquippedMounts")
        local slotIndex = scope:Computed(function(use, scope: typeof(scope))
            local assetId = use(props.ID)
            if not assetId then
                return
            end

            local equippedMounts = use(equippedMounts) or {}

            for slotIndex, equippedMount in equippedMounts do
                if equippedMount == assetId then
                    return slotIndex
                end
            end
        end)
        return {
            Equipped = scope:IsValid(slotIndex),
            EquippedData = scope:KeyOf(equippedMounts, slotIndex),
            EquippedIndex = slotIndex
        }
    end,
    Emote = function(scope: Fusion.Scope, props: Properties)
        local equippedEmotes = scope:KeyOf(props.PlayerData, "EquippedEmotes")
        local slotIndex = scope:Computed(function(use, scope: typeof(scope))
            local assetName = use(props.Asset)
            if not assetName then
                return
            end

            local equippedEmotes = use(equippedEmotes) or {}

            for slotIndex, equippedEmote in equippedEmotes do
                if equippedEmote == assetName then
                    return slotIndex
                end
            end
        end)
        return {
            Equipped = scope:IsValid(slotIndex),
            EquippedData = scope:KeyOf(equippedEmotes, slotIndex),
            EquippedIndex = slotIndex
        }
    end,
    Music = function(scope: Fusion.Scope, props: Properties)
        local lobbyMusic = scope:KeyOf(props.PlayerData, "Settings", "LobbyMusic")
        local slotIndex = scope:Output(table.find, lobbyMusic, props.Asset)

        return {
            Equipped = scope:IsValid(slotIndex),
            EquippedIndex = slotIndex
        }
    end,
    Title = function(scope: Fusion.Scope, props: Properties)
        local equippedTitle = scope:KeyOf(props.PlayerData, "ProfileData", "EquippedTitle")
        local isEquipped = scope:IsEqual(equippedTitle, props.ID)

        return {
            Equipped = isEquipped
        }
    end,
    ProfileBanner = function(scope: Fusion.Scope, props: Properties)
        local equippedBanner = scope:KeyOf(props.PlayerData, "ProfileData", "EquippedBanner")
        local isEquipped = scope:IsEqual(equippedBanner, props.Asset)

        return {
            Equipped = isEquipped
        }
    end,
    Skin = function(scope: Fusion.Scope, props: Properties)
        return {
            Equipped = props.Equipped,
            EquippedID = scope:KeyOf(props.Data, "Equipped"),
            EquippedType = "Unit"
        }
    end,
    Accessory = function(scope: Fusion.Scope, props: Properties)
        return {
            Equipped = props.Equipped,
            EquippedID = scope:KeyOf(props.Data, "Equipped"),
            EquippedType = "Unit"
        }
    end,
    Equipment = function(scope: Fusion.Scope, props: Properties)
        return {
            Equipped = props.Equipped,
            EquippedID = scope:KeyOf(props.Data, "Equipped"),
            EquippedType = "Unit"
        }
    end,
    Default = function(scope: Fusion.Scope, props: Properties)
        return { Equipped = props.Equipped }
    end
}

local function processor(scope: Fusion.Scope, props: Properties)
    local handler = scope:Computed(function(use)
        return handlers[use(props.Type)] or handlers[use(props.SubType)] or handlers.Default
    end)
    local assetEquipData = scope:Computed(function(use, scope: typeof(scope))
        local handler = use(handler)
        return handler(scope, props)
    end)

    return {
        Equipped = scope:KeyOf(assetEquipData, "Equipped"),
        EquippedData = scope:KeyOf(assetEquipData, "EquippedData"),
        EquippedIndex = scope:KeyOf(assetEquipData, "EquippedIndex"),
        EquippedID = scope:KeyOf(assetEquipData, "EquippedID"),
        EquippedType = scope:KeyOf(assetEquipData, "EquippedType")
    }
end

export type State = typeof(processor())
return processor
