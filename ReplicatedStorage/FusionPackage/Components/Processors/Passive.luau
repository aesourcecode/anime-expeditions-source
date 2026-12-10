local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

type Properties = {
    Passive: Fusion.UsedAs<string?>,
    Source: Fusion.UsedAs<string>?,
    GlowGradient: Fusion.UsedAs<ColorSequence?>?,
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
    local scope = innerScope(scope, Fusion, State)

    local passiveInfo = scope:KeyOf(Dependencies.Passives, "Passives", props.Passive)
    local description = scope:KeyOf(passiveInfo, "Description")

    local passiveType = scope:Computed(function(use, scope: typeof(scope))
        local source = use(props.Source)
        if source then
            return `{source} Passive`
        end
        return "Passive"
    end)

    local parameterValues = scope:Fallback(
        props.ParameterValues,
        scope:Computed(function(use, scope: typeof(scope))
            local parameterRolls = use(props.Values) or {}
            local passiveName = use(props.Passive)
            if passiveName then
                return Dependencies.Information.Passives:GetParameterValues(passiveName, parameterRolls)
            end
        end)
    )
    local maxParameterValues = scope:Computed(function(use, scope: typeof(scope))
        local parameterRolls = use(props.Values) or {}
        local passiveName = use(props.Passive)
        if passiveName then
            return Dependencies.Information.Passives:GetParameterValues(passiveName, parameterRolls, true)
        end
    end)

    local randomizedParameters = scope:Computed(function(use, scope: typeof(scope))
        local passiveInfo = use(passiveInfo) or {}
        local passiveParameters = passiveInfo.Parameters or {}
        local output = {}

        for parameterIndex, parameterInfo in passiveParameters do
            local min, max = parameterInfo.Min, parameterInfo.Max
            if min ~= max then
                output[parameterIndex] = true
            end
        end
        return output
    end)
    local hasRandomizedParameters = scope:IsGreaterThan(scope:Length(randomizedParameters), 0)

    -- A passive that overrides another (e.g. a unit equipment's) takes that passive's
    -- place in the list
    local allPassives = scope:KeyOf(Dependencies.Passives, "Passives")
    local layoutOrder = scope:Computed(function(use, scope: typeof(scope))
        local passiveInfo = use(passiveInfo) or {}
        local allPassives = use(allPassives) or {}

        for _, overriddenPassive in passiveInfo.Overrides or {} do
            local overriddenInfo = allPassives[overriddenPassive]
            if overriddenInfo and overriddenInfo.LayoutOrder then
                return overriddenInfo.LayoutOrder
            end
        end
        return passiveInfo.LayoutOrder
    end)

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
            local passiveName = use(props.Passive)
            local parameterValues = use(props.ParameterValues) or {}
            parameterRolls = Dependencies.Information.Passives:GetParameterRollsFromValues(passiveName, parameterValues)
        end
        return parameterRolls
    end)
    local rarity = scope:Computed(function(use, scope: typeof(scope))
        if not use(hasRandomizedParameters) then
            return
        end

        local passiveName = use(props.Passive)
        local parameterRolls = use(parameterRolls)
        local rerollableValues = Dependencies.Information.Passives:GetRerollableValues(passiveName, parameterRolls)
        return Dependencies.Information.Equipment:GetAverageRarity(rerollableValues)
    end)

    return {
        Info = passiveInfo,
        Passive = props.Passive,
        Type = passiveType,
        Values = parameterRolls,
        Source = props.Source,
        GlowGradient = props.GlowGradient,

        Name = scope:KeyOf(passiveInfo, "DisplayName"),
        Description = formattedDescription,
        Icon = scope:KeyOf(passiveInfo, "Icon"),
        Overrides = scope:KeyOf(passiveInfo, "Overrides"),
        RequiredUpgrade = scope:KeyOf(passiveInfo, "Upgrade"),
        LayoutOrder = layoutOrder,
        Gradient = scope:Switch(rarity)(Colors.Gradients, Colors.Gradients.BrightBlue),
        Rarity = rarity,

        Parameters = parameterValues,
        Rarities = parameterRarities,
        Gradients = parameterGradients,
        RandomizedParameters = randomizedParameters,
        HasRandomizedParameters = hasRandomizedParameters
    }
end

export type State = typeof(processor())
return processor
