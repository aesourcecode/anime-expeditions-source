local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")

local StatTypes = Dependencies.Information.StatPotential.Stats
local potentialGradients = {
    ["Z"] = Colors.Gradients.Godlike,
    ["SSS"] = Colors.Gradients.Legendary,
    ["SS"] = Colors.Gradients.Epic,
    ["S"] = Colors.Gradients.Rare
}

type Properties = {
    Data: Fusion.UsedAs<{}>?,
    [any]: any
}

local function getPotentialValue(statName: string, potential: string, rolledRange: number)
    local StatGrades = StatTypes[statName] or {}
    local potentialInfo = StatGrades[potential]

    if potentialInfo then
        local multiplier = potentialInfo.Multiplier
        local min, max = multiplier[1], multiplier[2]
        local range = max - min
        local value = min + (range * rolledRange)

        return math.round(value * 10) / 10
    end
end

local function getPotentialStates(scope: Fusion.Scope, stat: string, props: Properties)
    local potentialData = scope:KeyOf(props.Data, "StatPotential", stat)
    local potential = scope:KeyOf(potentialData, "Potential")
    local range = scope:KeyOf(potentialData, "Range")
    local isSpecial = scope:KeyOf(StatTypes, stat, potential, "Special")
    local orderedGrades = Dependencies.Information.StatPotential.OrderedGrades

    return {
        Stat = stat,
        Potential = potential,
        Range = range,

        Value = scope:Computed(function(use, scope: typeof(scope))
            local stat = use(stat)
            local range = use(range) or 0
            local potential = use(potential)
            if potential then
                return Dependencies.Information.StatPotential:GetStatValue(stat, potential, range)
            end
            return 0
        end),
        Gradient = scope:Computed(function(use, scope: typeof(scope))
            local potentialGrade = use(potential)
            local specialGradient = potentialGradients[potentialGrade]
            if specialGradient then
                return specialGradient
            end
            if potentialGrade then
                local index = Dependencies.Information.StatPotential:GetGradeOrder(potentialGrade)
                if index then
                    local alpha = 1 - index / #orderedGrades
                    return ColorSequence.new(Color3.fromHSV(alpha * 0.5, 1, 1))
                end
            end
            return Colors.Gradients.White
        end),
        IsSpecial = isSpecial
    }
end

export type PotentialStates = typeof(getPotentialStates())

return function(scope: Fusion.Scope, props: Properties)
    return {
        Damage = getPotentialStates(scope, "Damage", props),
        SPA = getPotentialStates(scope, "SPA", props),
        Range = getPotentialStates(scope, "Range", props),

        MaxEvolveGrade = Dependencies.Information.StatPotential.MaxEvolveGrade,
        OrderedGrades = Dependencies.Information.StatPotential.OrderedGrades
    }
end
