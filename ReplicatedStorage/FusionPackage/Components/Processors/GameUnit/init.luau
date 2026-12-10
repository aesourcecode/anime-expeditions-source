local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    GameUnitBuffValuesProcessor = require(Package.Components.Processors.GameUnit.GameUnitBuffValues),
    GameUnitEncounterBuff = require(Package.Components.Processors.GameUnit.GameUnitEncounterBuff),
    GameUnitPassivesProcessor = require(Package.Components.Processors.GameUnit.GameUnitPassives),
    GameUnitAbilitiesProcessor = require(Package.Components.Processors.GameUnit.GameUnitAbilities)
}

export type Properties = {
    Data: Fusion.UsedAs<{}>?,
    UnitData: Fusion.UsedAs<Types.UnitData>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local gameUnitData = scope:Freeze(props.Data)
    local unitData = scope:Fallback(props.UnitData, scope:Freeze(scope:KeyOf(gameUnitData, "UnitData")))
    local gameUnitId = scope:KeyOf(gameUnitData, "ID")
    local equipmentData = scope:Freeze(scope:KeyOf(gameUnitData, "EquipmentData"))
    local unitDataWithEquipmentData = scope:Computed(function(use, scope: typeof(scope))
        local unitData = use(unitData)
        local equipmentData = use(equipmentData)
        if typeof(unitData) ~= "table" or not equipmentData then
            return unitData
        end

        local output = table.clone(unitData)
        output.EquipmentData = equipmentData
        return output
    end)

    local _gameValues = scope:Freeze(scope:KeyOf(gameUnitData, "GameValues"))
    local unitStates = scope:UnitProcessor({
        Data = unitDataWithEquipmentData
    })
    local owner = scope:KeyOf(gameUnitData, "Owner")
    local isOwner = scope:IsEqual(owner, Players.LocalPlayer)

    local skinName = scope:KeyOf(gameUnitData, "SkinName")
    local accessoryName = scope:KeyOf(gameUnitData, "AccessoryName")

    local transformation = scope:KeyOf(gameUnitData, "Transformation")
    local transformedAsset = scope:Computed(function(use, scope: typeof(scope))
        if use(skinName) then
            return use(unitStates.Asset)
        end
        return use(transformation) or use(unitStates.Asset)
    end)
    local unitModel = scope:AssetModel(
        transformedAsset,
        scope:Computed(function(use, scope: typeof(scope))
            return { Shiny = use(unitStates.Shiny), Skin = use(skinName), Owner = use(owner) }
        end)
    )
    -- The transformed model can sit differently from the base one, so it may bring its
    -- own framing
    local skinInfo = scope:KeyOf(Dependencies.Assets, skinName)
    local transformationOffsets = scope:KeyOf(unitStates.Info, "TransformationViewportOffsets")
    local shinyTransformationOffsets = scope:KeyOf(unitStates.Info, "ShinyTransformationViewportOffsets")
    local baseViewportOffset = scope:KeyOf(unitStates.Info, "ViewportOffset")
    local viewportOffset = scope:Computed(function(use, scope: typeof(scope))
        local skinInfo = use(skinInfo)
        if use(skinName) and skinInfo then
            return skinInfo.ViewportOffset or CFrame.identity
        end
        local transformation = use(transformation)
        local shinyOffsets = use(unitStates.Shiny) and use(shinyTransformationOffsets)
        if transformation and shinyOffsets and shinyOffsets[transformation] and not use(skinName) then
            return shinyOffsets[transformation]
        end
        local offsets = use(transformationOffsets)
        if transformation and offsets and offsets[transformation] and not use(skinName) then
            return offsets[transformation]
        end
        return use(baseViewportOffset)
    end)

    -- Upgrades
    local upgrade = scope:KeyOf(gameUnitData, "Upgrade")
    local maxUpgrade = scope:Fallback(scope:KeyOf(gameUnitData, "MaxUpgrade"), unitStates.MaxUpgrade)
    local isUnupgradeable = scope:KeyOf(gameUnitData, "Unupgradeable")
    local hasUpgrade = scope:Computed(function(use, scope: typeof(scope))
        local upgrade = use(upgrade) or 0
        local maxUpgrade = use(maxUpgrade) or 0
        return upgrade < maxUpgrade
    end)
    local isUpgradeable = scope:And(scope:Not(unitStates.IsUnupgradeable), isOwner, hasUpgrade)

    local autoUpgradePriority = scope:KeyOf(Dependencies.GamePlayerState, "AutoUpgradePriorities", gameUnitId)
    local isAutoUpgradeEnabled = scope:IsValid(autoUpgradePriority, "number")

    -- Info
    local passives = scope:GameUnitPassivesProcessor({
        GameData = gameUnitData
    })
    local abilities = scope:GameUnitAbilitiesProcessor({
        GameData = gameUnitData
    })

    local hasPassives = scope:IsFilled(passives)
    local hasAbilities = scope:IsFilled(abilities)

    local allowedTargetPriorities = scope:Output(Actions.GetAllowedUnitTargeting, unitStates.Current)
    local targetPriorityCount = scope:Length(allowedTargetPriorities)
    local hasTargetPriorities = scope:IsGreaterThan(targetPriorityCount, 1)

    -- Buffs
    local buffs = scope:KeyOf(Dependencies.Buffs, gameUnitId)
    local unwrappedBuffs = scope:Freeze(scope:Computed(function(use, scope: typeof(scope))
        local buffs = use(buffs) or {}
        local output = {}

        for buffId, buffState in buffs do
            output[buffId] = use(buffState)
        end
        return output
    end))
    local buffCount = scope:Length(unwrappedBuffs)
    local encounterBuff = scope:GameUnitEncounterBuff(gameUnitId)
    local hasBuffs = scope:Or(scope:IsGreaterThan(buffCount, 0), scope:IsValid(encounterBuff))

    return Utils.merge(unitStates, {
        HasUnit = scope:IsValid(gameUnitData),
        UnitData = unitDataWithEquipmentData,
        GameData = gameUnitData,
        GameUnitID = gameUnitId,
        CFrame = scope:KeyOf(gameUnitData, "CFrame"),
        GameID = scope:KeyOf(gameUnitData, "GameID"),
        UnitID = scope:KeyOf(gameUnitData, "UnitID"),
        Element = scope:Fallback(scope:KeyOf(gameUnitData, "Element"), unitStates.Element),
        -- Live from the game unit, so in-match swaps (e.g. Byakuya's Full Release to
        -- Magical) show
        Archetype = scope:Fallback(scope:KeyOf(gameUnitData, "Archetype"), unitStates.Archetype),
        Skin = skinName,
        Accessory = accessoryName,
        Model = unitModel,
        TransformedAsset = transformedAsset,
        ViewportOffset = viewportOffset,
        Owner = owner,
        IsOwner = isOwner,
        SellValue = scope:KeyOf(gameUnitData, "SellValue"),
        TargetPosition = scope:KeyOf(gameUnitData, "TargetPosition"),
        TargetPriority = scope:KeyOf(gameUnitData, "TargetPriority"),
        TargetPriorityCount = targetPriorityCount,
        HasTargetPriorities = hasTargetPriorities,

        Upgrade = upgrade,
        MaxUpgrade = maxUpgrade,
        HasUpgrade = hasUpgrade,
        AutoUpgradePriority = autoUpgradePriority,
        IsAutoUpgradeEnabled = isAutoUpgradeEnabled,

        IsUpgradeable = isUpgradeable,
        IsUnupgradeable = isUnupgradeable,
        IsUnsellable = scope:KeyOf(gameUnitData, "Unsellable"),
        Locked = scope:KeyOf(gameUnitData, "Locked"),

        IsPhantom = scope:KeyOf(gameUnitData, "IsPhantom"),

        Kills = scope:KeyOf(gameUnitData, "Kills"),
        Takedowns = scope:KeyOf(gameUnitData, "Takedowns"),
        TotalDamage = scope:KeyOf(gameUnitData, "TotalDamage"),
        DPS = scope:KeyOf(Dependencies.GameUnitDPS, gameUnitId),
        Equipment = equipmentData,
        Passives = passives,
        HasPassives = hasPassives,
        Abilities = abilities,
        HasAbilities = hasAbilities,
        Buffs = unwrappedBuffs,
        HasBuffs = hasBuffs,
        BuffMultipliers = scope:GameUnitBuffValuesProcessor(unwrappedBuffs)
    })
end

export type State = typeof(processor())
return processor
