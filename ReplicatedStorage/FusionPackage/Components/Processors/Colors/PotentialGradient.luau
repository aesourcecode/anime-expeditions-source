local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local potentialGradients = {
    ["Z"] = Colors.Gradients.Godlike,
    ["SSS"] = Colors.Gradients.Legendary,
    ["SS"] = Colors.Gradients.Epic,
    ["S"] = Colors.Gradients.Rare
}

type Properties = {
    Potential: Fusion.UsedAs<string?>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local orderedGrades = Dependencies.Information.StatPotential.OrderedGrades

    return scope:Computed(function(use, scope: typeof(scope))
        local potentialGrade = use(props.Potential)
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
    end)
end
