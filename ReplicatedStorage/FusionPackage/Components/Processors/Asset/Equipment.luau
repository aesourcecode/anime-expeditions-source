local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Presentation = require(Package.Content.EquipmentPresentation)
local Components = {
    AssetModel = require(Package.Components.Processors.Asset.AssetModel),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    PassiveProcessor = require(Package.Components.Processors.Passive),
    AbilityProcessor = require(Package.Components.Processors.Ability)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?,
    PreviewRange: boolean?,
    DisplayQuality: boolean?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local assetStates: AssetDataProcessor.State = props.AssetStates
        or scope:AssetDataProcessor(Utils.merge(props, {
            AssetType = "Equipment"
        }))
    local assetData = scope:Fallback(
        scope:Freeze(assetStates.Data),
        scope:Computed(function(use, scope: typeof(scope))
            return { Asset = use(assetStates.Asset) }
        end)
    )
    local authoredRarity = scope:KeyOf(assetStates.Info, "Rarity")
    local presentation = scope:Computed(function(use)
        return Presentation.GetByRarity(use(authoredRarity))
    end)
    local passiveGradient = scope:KeyOf(presentation, "PassiveGradient")
    local requiredUnitInfo = scope:KeyOf(Dependencies.Assets, assetStates.RequiredUnit)
    local description = scope:Computed(function(use)
        local description = use(assetStates.Description)
        if description and description ~= "" then
            return description
        end
        if use(assetStates.SubType) ~= "Unit" then
            return description
        end

        local unitInfo = use(requiredUnitInfo)
        local unitName = unitInfo and unitInfo.DisplayName
        if unitName then
            return `{unitName}'s Unit Equipment`
        end
        return description
    end)
    local rawStats = scope:KeyOf(assetData, "Stats")
    local equipmentStats = scope:KeyOf(assetStates.Info, "Stats")

    local calculatedStats = scope:Computed(function(use, scope: typeof(scope))
        local assetData = use(assetData)
        return Dependencies.Information.Equipment:GetCalculatedStats(assetData)
    end)
    local maxStats = scope:Computed(function(use, scope: typeof(scope))
        local assetData = use(assetData)
        return Dependencies.Information.Equipment:GetCalculatedStats(assetData, true)
    end)
    local randomizedStats = scope:Computed(function(use, scope: typeof(scope))
        local equipmentStats = use(equipmentStats) or {}
        local output = {}

        for index, statInfo in equipmentStats do
            for statIndex, values in statInfo.Values do
                if type(values) ~= "table" then
                    continue
                end
                if values.Min ~= values.Max then
                    output[index] = true
                end
            end
        end
        return output
    end)
    local hasRandomizedStats = scope:IsGreaterThan(scope:Length(randomizedStats), 0)
    local rerollAmount = scope:KeyOf(assetStates.Data, "RerollAmount")

    local statRolls = scope:Computed(function(use, scope: typeof(scope))
        local equipmentStats = use(equipmentStats) or {}
        local rawStats = use(rawStats) or {}
        local output = {}

        for index, statInfo in equipmentStats do
            local statData = rawStats[index] or {}
            output[index] = statData.Value or 0
        end
        return output
    end)

    local statRarities = scope:ForPairs(scope:StableKeys(statRolls), function(use, scope: typeof(scope), index: number)
        local isRandomized = scope:KeyOf(randomizedStats, index)
        local statRoll = scope:KeyOf(statRolls, index)

        return index,
            scope:Computed(function(use, scope: typeof(scope))
                if use(isRandomized) then
                    local statRoll = use(statRoll)
                    return Dependencies.Information.Equipment:GetStatRarity(statRoll)
                end
            end)
    end)
    local statGradients = scope:ForValues(
        statRarities,
        function(use, scope: typeof(scope), rarity: Fusion.UsedAs<string>)
            return scope:Switch(rarity)(Colors.Gradients, Colors.Gradients.Grey)
        end
    )
    local hasStats = scope:IsFilled(calculatedStats)

    -- Passives
    local equipmentPassiveData = scope:KeyOf(assetData, "Passives")
    local equipmentPassives = scope:Fallback(scope:KeyOf(assetStates.Info, "Passives"), {})
    local passives = scope:ForPairs(
        equipmentPassives,
        function(use, scope: typeof(scope), index: number, possiblePassives: { string })
            local passiveData = scope:KeyOf(equipmentPassiveData, index)
            local passiveIndex = scope:TKeyOf(passiveData, { "Type" }, 1)
            local passiveRolls = scope:TKeyOf(passiveData, { "Values" }, {})

            return index,
                table.freeze(scope:PassiveProcessor({
                    Passive = scope:KeyOf(possiblePassives, passiveIndex),
                    Values = passiveRolls,
                    Source = "Equipment",
                    GlowGradient = passiveGradient,
                    PreviewRange = props.PreviewRange,
                    DisplayQuality = props.DisplayQuality
                }))
        end
    )
    local hasPassives = scope:IsFilled(passives)

    -- Abilities
    local equipmentAbilityData = scope:KeyOf(assetData, "Abilities")
    local equipmentAbilities = scope:Fallback(scope:KeyOf(assetStates.Info, "Abilities"), {})

    local abilities = scope:ForPairs(
        equipmentAbilities,
        function(use, scope: typeof(scope), index: number, possibleAbilities: { string })
            local abilityData = scope:KeyOf(equipmentAbilityData, index)
            local abilityIndex = scope:Fallback(scope:KeyOf(abilityData, "Type"), 1)
            local abilityRolls = scope:Fallback(scope:KeyOf(abilityData, "Values"), {})

            return index,
                table.freeze(scope:AbilityProcessor({
                    Ability = scope:KeyOf(possibleAbilities, abilityIndex),
                    Values = abilityRolls,
                    Source = "Equipment",
                    PreviewRange = props.PreviewRange,
                    DisplayQuality = props.DisplayQuality
                }))
        end
    )
    local hasAbilities = scope:IsFilled(abilities)

    local isRerollable = scope:Computed(function(use, scope: typeof(scope))
        if use(hasRandomizedStats) then
            return true
        end
        local passives = use(passives)
        for index, passiveStates in passives do
            if use(passiveStates.HasRandomizedParameters) then
                return true
            end
        end
        local abilities = use(abilities)
        for index, abilityStates in abilities do
            if use(abilityStates.HasRandomizedParameters) then
                return true
            end
        end
        return false
    end)

    local rarity = scope:Computed(function(use, scope: typeof(scope))
        if use(authoredRarity) == "Exalted" then
            return "Exalted"
        end
        if use(assetStates.SubType) == "Standard" then
            local assetInfo = use(assetStates.Info) or {}
            local assetData = use(assetData) or {}
            local statRolls = use(statRolls) or {}
            local combinedRolls = table.clone(statRolls)

            for _, key in { "Passives", "Abilities" } do
                local values = assetData[key]
                if not values then
                    continue
                end

                local info = assetInfo[key]
                if not info then
                    continue
                end

                for index, data in values do
                    local typeIndex = data.Type
                    local values = data.Values
                    if not values then
                        continue
                    end

                    local possibleTypes = info[index]
                    if not possibleTypes then
                        continue
                    end

                    local name = possibleTypes[typeIndex] or possibleTypes[1]
                    if not name then
                        continue
                    end

                    local rerollableValues = Dependencies.Information[key]:GetRerollableValues(name, values)
                    if not rerollableValues then
                        continue
                    end

                    Utils.Table.MutExtend(combinedRolls, rerollableValues)
                end
            end
            return Dependencies.Information.Equipment:GetRarity(combinedRolls)
        end
        return use(authoredRarity) or "Secret"
    end)

    return Utils.merge(assetStates, {
        Data = assetData,
        EquipmentType = assetStates.SubType,
        Description = description,
        Presentation = presentation,
        PresentationLabel = scope:Fallback(
            scope:KeyOf(presentation, "Label"),
            scope:Output(string.format, "%s Equipment", assetStates.SubType)
        ),
        AccentGradient = scope:KeyOf(presentation, "AccentGradient"),
        PassiveGradient = passiveGradient,
        PreviewRange = props.PreviewRange or scope:IsEmpty(statRolls),
        DisplayQuality = props.DisplayQuality or false,
        Gradient = scope:Switch(rarity)(Colors.Gradients, Colors.Gradients.White),
        Rarity = rarity,
        Rarities = statRarities,
        Gradients = statGradients,

        RawStats = rawStats,
        Stats = calculatedStats,
        MaxStats = maxStats,
        HasStats = hasStats,
        RandomizedStats = randomizedStats,
        IsRerollable = isRerollable,
        RerollAmount = rerollAmount,

        Passives = passives,
        HasPassives = hasPassives,
        Abilities = abilities,
        HasAbilities = hasAbilities
    })
end

export type State = typeof(processor())
return processor
