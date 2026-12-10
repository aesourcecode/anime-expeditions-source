local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    GameUnitCooldownProcessor = require(Package.Components.Processors.GameUnit.GameUnitCooldown)
}

type Properties = {
    Ability: Fusion.UsedAs<string?>,
    GameUnitID: Fusion.UsedAs<string>?,
    GameID: Fusion.UsedAs<string>?,
    Source: Fusion.UsedAs<string>?,
    Values: Fusion.UsedAs<{
        [number]: number
    }?>,
    ParameterValues: Fusion.UsedAs<{
        [number]: number
    }?>,
    PreviewRange: boolean?,
    DisplayQuality: boolean?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local abilityInfo = scope:KeyOf(Dependencies.Abilities, "Abilities", props.Ability)
    local description = scope:KeyOf(abilityInfo, "Description")

    local abilityType = scope:Computed(function(use, scope: typeof(scope))
        local source = use(props.Source)
        if source then
            return `{source} Ability`
        end
        return "Ability"
    end)

    local parameterValues = scope:Fallback(
        props.ParameterValues,
        scope:Computed(function(use, scope: typeof(scope))
            local parameterRolls = use(props.Values) or {}
            local abilityName = use(props.Ability)
            if abilityName then
                return Dependencies.Information.Abilities:GetParameterValues(abilityName, parameterRolls)
            end
        end)
    )
    local maxParameterValues = scope:Computed(function(use, scope: typeof(scope))
        local parameterRolls = use(props.Values) or {}
        local abilityName = use(props.Ability)
        if abilityName then
            return Dependencies.Information.Abilities:GetParameterValues(abilityName, parameterRolls, true)
        end
    end)

    local randomizedParameters = scope:Computed(function(use, scope: typeof(scope))
        local abilityInfo = use(abilityInfo) or {}
        local abilityParameters = abilityInfo.Parameters or {}
        local output = {}

        for parameterIndex, parameterInfo in abilityParameters do
            local min, max = parameterInfo.Min, parameterInfo.Max
            if min ~= max then
                output[parameterIndex] = true
            end
        end
        return output
    end)
    local hasRandomizedParameters = scope:IsGreaterThan(scope:Length(randomizedParameters), 0)

    local formattedDescription = scope:Computed(function(use, scope: typeof(scope))
        local description = use(description) or ""
        local parameterValues = use(parameterValues)
        local maxParameterValues = if props.PreviewRange then use(maxParameterValues) else nil
        local displayQuality = use(props.DisplayQuality)
        local output = description

        output = string.gsub(output, "%b{}", function(token)
            local index = tonumber(token:sub(2, -2))
            local value = parameterValues[index]

            if value ~= nil then
                local formattedValue = Utils.transparency(Utils.weight(tostring(value), "ExtraBold"), 0)
                local maxValue = maxParameterValues and maxParameterValues[index]

                if maxValue and maxValue ~= value then
                    formattedValue ..= Utils.transparency(Utils.weight(` to {maxValue}`, "ExtraBold"), 0)
                end
                if displayQuality then
                    local randomizedParameters = use(randomizedParameters)
                    if randomizedParameters[index] then
                        local parameterRolls = use(props.Values) or {}
                        local parameterRoll = parameterRolls[index] or 0
                        local text = `({Utils.roundNumber(parameterRoll * 100, 1)}%) `
                        formattedValue = Utils.transparency(Utils.weight(text, "SemiBold"), 0.5) .. formattedValue
                    end
                end
                return formattedValue
            end
            return ""
        end)
        return output
    end)
    local parameterRarities = scope:Computed(function(use, scope: typeof(scope))
        local randomizedParameters = use(randomizedParameters) or {}
        local parameterValues = use(props.Values) or {}
        local output = {}

        for index, roll in parameterValues do
            if not randomizedParameters[index] then
                continue
            end
            output[index] = Dependencies.Information.Equipment:GetStatRarity(roll)
        end
        return output
    end)
    local parameterGradients = scope:ForValues(parameterRarities, function(use, scope: typeof(scope), rarity: string)
        local gradient = Colors.Gradients[rarity] or Colors.Gradients.White
        return Utils.overlay(gradient)
    end)

    local parameterRolls = scope:Computed(function(use, scope: typeof(scope))
        local parameterRolls = use(props.Values)
        if not parameterRolls then
            local abilityName = use(props.Ability)
            local parameterValues = use(props.ParameterValues) or {}
            parameterRolls =
                Dependencies.Information.Abilities:GetParameterRollsFromValues(abilityName, parameterValues)
        end
        return parameterRolls
    end)
    local rarity = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasRandomizedParameters) then
            return
        end

        local abilityName = use(props.Ability)
        local parameterRolls = use(parameterRolls)
        local rerollableValues = Dependencies.Information.Abilities:GetRerollableValues(abilityName, parameterRolls)
        return Dependencies.Information.Equipment:GetAverageRarity(rerollableValues)
    end)

    local maximumUses = scope:KeyOf(abilityInfo, "Uses")
    -- PerPlayer / Global pools are mirrored into each sharing unit's AbilityUses (server
    -- AbilityUses)
    local usesType = scope:Fallback(scope:KeyOf(abilityInfo, "UsesType"), "Local")
    local remainingUses = scope:Fallback(
        props.RemainingUses,
        scope:KeyOf(Dependencies.GameUnits, props.GameUnitID, "AbilityUses", props.Ability),
        maximumUses
    )
    local hasUses = scope:IsValid(maximumUses, "number")
    local isOutOfUses = scope:Computed(function(use)
        return use(hasUses) and (use(remainingUses) or 0) <= 0
    end)

    local cooldownStates = scope:GameUnitCooldownProcessor({
        Name = props.Ability,
        GameUnitID = props.GameUnitID,
        GamePlayerID = props.GamePlayerID,
        GameID = props.GameID
    })

    return {
        Info = abilityInfo,
        Ability = props.Ability,
        Type = abilityType,
        Values = props.Values,
        Source = props.Source,

        Name = scope:KeyOf(abilityInfo, "DisplayName"),
        Description = formattedDescription,
        Icon = scope:KeyOf(abilityInfo, "Icon"),
        AbilityGradient = scope:KeyOf(abilityInfo, "Gradient"),
        Overrides = scope:KeyOf(abilityInfo, "Overrides"),
        RequiredUpgrade = scope:KeyOf(abilityInfo, "Upgrade"),
        Cooldown = scope:KeyOf(abilityInfo, "Cooldown"),
        CooldownType = scope:KeyOf(abilityInfo, "CooldownType"),
        AutoUseAllowed = scope:KeyOf(abilityInfo, "AutoUseAllowed"),
        LayoutOrder = scope:KeyOf(abilityInfo, "LayoutOrder"),
        Gradient = scope:Switch(rarity)(Colors.Gradients, Colors.Gradients.BrightPurple),
        Rarity = rarity,

        Parameters = parameterValues,
        Rarities = parameterRarities,
        Gradients = parameterGradients,

        CooldownStates = cooldownStates,
        MaximumUses = maximumUses,
        UsesType = usesType,
        RemainingUses = remainingUses,
        HasUses = hasUses,
        IsOutOfUses = isOutOfUses,
        RandomizedParameters = randomizedParameters,
        HasRandomizedParameters = hasRandomizedParameters
    }
end

export type State = typeof(processor())
return processor
