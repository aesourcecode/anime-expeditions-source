local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    StatPotential = require(Package.Components.Processors.StatPotential),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?,
    Skin: Fusion.UsedAs<string>?,
    Cost: Fusion.UsedAs<number>?,
    Upgrade: Fusion.UsedAs<number>?,
    UpgradeOffset: Fusion.UsedAs<number>?,
    Transformation: Fusion.UsedAs<string>?,
    ModelRepresentation: Fusion.UsedAs<string>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- debug.profilebegin("UnitProcessorInit")
    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "Unit"
        }))

    local skinId = scope:KeyOf(assetStates.Data, "Skin")
    local skinData = scope:KeyOf(Dependencies.SkinData, skinId)
    local skinName =
        scope:TKeyOf(assetStates.Data, { "SkinName" }, scope:Fallback(props.Skin, scope:KeyOf(skinData, "Asset")))

    local accessoryId = scope:KeyOf(assetStates.Data, "Accessory")
    local accessoryData = scope:KeyOf(Dependencies.AccessoryData, accessoryId)
    local accessoryName = scope:KeyOf(accessoryData, "Asset")
    local _isAccessoryEquipped = scope:IsValid(accessoryName)

    local element = scope:KeyOf(assetStates.Info, "Element")
    local archetype = scope:KeyOf(assetStates.Info, "Archetype")

    local isTraitless = scope:TKeyOf(Dependencies.GameModifiers, { "Traitless" }, false)
    local trait = scope:Switch(isTraitless)({
        [false] = scope:KeyOf(assetStates.Data, "Trait")
    })
    local traitInfo = scope:KeyOf(Dependencies.Information.Traits.TraitData, trait)

    local upgradeInfo = scope:KeyOf(assetStates.Info, "UpgradeInfo")
    local maxUpgrade = scope:Computed(function(use)
        local upgradeInfo = use(upgradeInfo) or {}
        local output = 0

        for upgrade in upgradeInfo do
            if upgrade == 0 then
                continue
            end
            output += 1
        end
        return output
    end)

    local transformedAsset = scope:Fallback(props.Transformation, assetStates.Asset)
    local modelRepresentation = props.ModelRepresentation
        and scope:Computed(function(use, scope: typeof(scope))
            if use(props.Transformation) or use(accessoryId) or use(accessoryName) then
                return
            end
            return use(props.ModelRepresentation)
        end)
    local unitModel = scope:AssetModel(
        transformedAsset,
        scope:Computed(function(use, scope: typeof(scope))
            return { Shiny = use(assetStates.Shiny), Skin = use(skinName) }
        end),
        modelRepresentation
    )

    local skinInfo = scope:KeyOf(Dependencies.Assets, skinName)
    local viewportOffset = scope:Computed(function(use)
        local skinInfo = use(skinInfo)
        if use(skinName) and skinInfo then
            return skinInfo.ViewportOffset or CFrame.identity
        end
        return use(assetStates.ViewportOffset)
    end)

    -- Leveling
    local level = scope:KeyOf(assetStates.Data, "Level")
    local totalExp = scope:KeyOf(assetStates.Data, "EXP")

    local currentExp = scope:Computed(function(use, scope: typeof(scope))
        local UnitLevelInfo = Dependencies.Information.UnitLevelInfo
        if UnitLevelInfo.GetTotalLevelEXP then
            local level = use(level) or 1
            local totalExp = use(totalExp) or 0

            return totalExp - UnitLevelInfo:GetTotalLevelEXP(level)
        end
    end)
    local maxExp = scope:Computed(function(use, scope: typeof(scope))
        local maxLevel = Dependencies.Information.UnitLevelInfo.MaxLevel
        local level = use(level) or 1
        return Dependencies.Information.UnitLevelInfo:GetLevelEXP(math.min(level + 1, maxLevel))
    end)

    local currentWorthiness = scope:KeyOf(assetStates.Data, "Worthiness")
    local worthinessProgress = scope:Computed(function(use, scope: typeof(scope))
        local worthinessPerRoll = Dependencies.Information.StatPotential.WorthinessPerRoll
        local maxWorthiness = Dependencies.Information.StatPotential.MaxWorthiness
        local currentWorthiness = use(currentWorthiness) or 0
        local progress = math.clamp(currentWorthiness, 0, maxWorthiness) / worthinessPerRoll
        return math.round(progress * 100)
    end)

    -- Placement Limit
    local traitPlacementLimit = scope:KeyOf(traitInfo, "PlacementLimit")
    local unitPlacementLimit = scope:KeyOf(assetStates.Info, "PlacementLimit")
    local hotbarPlacementLimit = scope:KeyOf(assetStates.EquippedData, "PlacementLimit")
    local isHelper = scope:KeyOf(assetStates.Data, "IsHelper")
    local isMirrorCopy = scope:KeyOf(assetStates.Data, "MirrorCopy")
    local gamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")
    local eventId = scope:KeyOf(Dependencies.GameState, "Parameters", "EventId")

    local finalPlacementLimit = scope:Computed(function(use, scope: typeof(scope))
        if use(isHelper) then
            local unitName = use(assetStates.Asset)
            if use(gamemode) == "Event" and use(eventId) == "Summer2026Event" then
                if use(isMirrorCopy) and unitName and not Dependencies.UnitUtils:IsUnitNameFarm(unitName) then
                    return math.huge
                end
                local placementLimit = use(unitPlacementLimit) or math.huge
                if not use(isTraitless) then
                    placementLimit = math.min(placementLimit, use(traitPlacementLimit) or math.huge)
                end
                return placementLimit
            end
            if
                use(gamemode) == "Event"
                and use(eventId) == "CreatorSpotlight"
                and unitName
                and Dependencies.UnitUtils:IsUnitNameFarm(unitName)
            then
                return math.min(use(unitPlacementLimit) or math.huge, use(traitPlacementLimit) or math.huge)
            end
            return math.huge
        end

        local hotbarPlacementLimit = use(hotbarPlacementLimit)
        if hotbarPlacementLimit then
            return hotbarPlacementLimit
        end

        local placementLimit = use(unitPlacementLimit) or math.huge
        if not use(isTraitless) then
            local traitPlacementLimit = use(traitPlacementLimit) or math.huge
            placementLimit = math.min(placementLimit, traitPlacementLimit)
        end
        return hotbarPlacementLimit or placementLimit
    end)

    -- Evolutions
    local evolvedUnitName = scope:Computed(function(use, scope: typeof(scope))
        local unitName = use(assetStates.Asset)
        if unitName then
            return Dependencies.Information.Evolutions:GetFirstEvolvedUnit(unitName)
        end
    end)
    local isEvolved = scope:Computed(function(use, scope: typeof(scope))
        local unitName = use(assetStates.Asset)
        return Dependencies.Information.Evolutions:IsEvolvedUnit(unitName)
    end)
    local _hasEvolution = scope:IsValid(evolvedUnitName, "string")

    -- Equipment
    local equipmentSlotTypes = scope:Computed(function(use, scope: typeof(scope))
        local rarity = use(assetStates.Rarity)
        local isEvolved = use(isEvolved)
        return Dependencies.Information.Equipment:GetSlotTypes(rarity, isEvolved, use(assetStates.Asset))
    end)
    local equipmentStableKeys = scope:StableKeys(equipmentSlotTypes)
    local equipment = scope:Freeze(scope:KeyOf(assetStates.Data, "Equipment"))

    local toMerge = {
        HasUnit = assetStates.HasAsset,
        UnitData = assetStates.Data,
        Model = unitModel,
        ViewportOffset = viewportOffset,
        Element = element,
        HasElement = scope:IsValid(element),
        Archetype = archetype,
        HasArchetype = scope:IsValid(archetype),
        Cost = props.Cost,

        UpgradeInfo = upgradeInfo,
        Upgrade = props.Upgrade,
        UpgradeOffset = props.UpgradeOffset,
        MaxUpgrade = maxUpgrade,
        PlacementLimit = finalPlacementLimit,

        Trait = trait,
        HasTrait = scope:IsValid(trait),
        TraitPity = scope:KeyOf(assetStates.Data, "TraitPity"),
        Ascension = scope:KeyOf(assetStates.Data, "Ascension"),
        Level = level,
        MaxLevel = Dependencies.Information.UnitLevelInfo.MaxLevel,
        IsMaxLevel = scope:IsEqual(level, Dependencies.Information.UnitLevelInfo.MaxLevel),
        Exp = currentExp,
        TotalExp = totalExp,
        MaxExp = maxExp,
        Training = scope:KeyOf(assetStates.Data, "InTrainingGrounds"),
        TotalTakedowns = scope:KeyOf(assetStates.Data, "TotalTakedowns"),

        EquippedSkinID = skinId,
        Skin = skinName,
        SkinData = skinData,

        EquippedAccessoryID = accessoryId,
        Accessory = accessoryName,
        AccessoryData = accessoryData,
        AoEColor = scope:KeyOf(assetStates.Data, "AOEColor"),

        -- Equipment
        Equipment = equipment,
        EquipmentData = scope:KeyOf(assetStates.Data, "EquipmentData"),
        EquipmentSlotTypes = equipmentSlotTypes,
        EquipmentSlotStableKeys = equipmentStableKeys,

        -- Stats
        StatPotential = scope:StatPotential({
            Data = assetStates.Data
        }),
        RawWorthiness = currentWorthiness,
        Worthiness = worthinessProgress,
        IsEvolved = isEvolved,
        EvolvedUnit = evolvedUnitName
    }
    local output = Utils.merge(assetStates, toMerge)
    -- debug.profileend()
    return output
end

export type State = typeof(processor())
return processor
