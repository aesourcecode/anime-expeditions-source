--[[
    Overwrites base unit states to properly display showcased profile units
]]

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ProfileProcessor = require(Package.Components.Processors.Profile)
local Components = {
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    AssetModel = require(Package.Components.Processors.Asset.AssetModel)
}

type Properties = {
    ProfileStates: ProfileProcessor.State,
    Index: Fusion.UsedAs<number>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local profileStates = props.ProfileStates
    local unitId = scope:KeyOf(profileStates.UnitShowcase, scope:ToString(props.Index))
    local unitData = scope:KeyOf(profileStates.UnitData, unitId)
    local trait = scope:KeyOf(unitData, "Trait")
    local unitStates = scope:UnitProcessor({
        Data = unitData,
        PlayerData = profileStates.PlayerData
    })

    local skinId = scope:KeyOf(unitStates.Data, "Skin")
    local skinData = scope:KeyOf(profileStates.PlayerData, "SkinData", skinId)
    local skinName = scope:KeyOf(skinData, "Asset")
    local _isSkinEquipped = scope:IsValid(skinName)

    local accessoryId = scope:KeyOf(unitStates.Data, "Accessory")
    local accessoryData = scope:KeyOf(profileStates.PlayerData, "AccessoryData", accessoryId)
    local accessoryName = scope:KeyOf(accessoryData, "Asset")
    local _isAccessoryEquipped = scope:IsValid(skinName)

    local unitModel = scope:AssetModel(
        unitStates.Asset,
        scope:Computed(function(use, scope: typeof(scope))
            local ownerId = use(profileStates.UserId)
            return {
                Shiny = use(unitStates.Shiny),
                Skin = use(skinName),
                Owner = ownerId and { UserId = ownerId }
            }
        end)
    )

    return Utils.merge(unitStates, {
        Model = unitModel,
        Trait = trait,
        HasTrait = scope:IsValid(trait),

        EquippedSkinID = skinId,
        Skin = skinName,
        SkinData = skinData,

        EquippedAccessoryID = accessoryId,
        Accessory = accessoryName,
        AccessoryData = accessoryData
    })
end

export type State = typeof(processor())
return processor
