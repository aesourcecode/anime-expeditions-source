local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Utils = require(Package.Utils)

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    StyledTextLabel = StyledTextLabel
}

type Properties = StyledTextLabel.Properties & {
    EquipmentMultiplier: Fusion.UsedAs<number>?,
    [any]: any
}
local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    TextSize = 20,
    TextTransparency = 0.25,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
    TextXAlignment = Enum.TextXAlignment.Right
}

return function(scope: Fusion.Scope, props: Properties)
    local props = Utils.merge(DefaultProperties, props)
    local value = scope:Computed(function(use, scope: typeof(scope))
        local equipmentMultiplier = use(props.EquipmentMultiplier) or 0
        local rounded = Utils.roundNumber(equipmentMultiplier, 1)
        local sign = if rounded >= 0 then "+" else ""
        return `({sign}{rounded}%)`
    end)

    return scope:StyledTextLabel(Utils.merge(props, {
        Text = value
    }))
end
