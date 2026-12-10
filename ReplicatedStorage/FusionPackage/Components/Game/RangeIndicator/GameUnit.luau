local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    UnitIndicatorColor = require(Package.Components.Processors.UnitIndicatorColor),
    RangeIndicator = require(Package.Components.Game.RangeIndicator),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
}

type Properties = {
    GameUnitData: Fusion.UsedAs<{}>?,
    GameUnit: Fusion.UsedAs<Model>?,
    Color: Fusion.UsedAs<Color3>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local range = scope:KeyOf(props.GameUnitData, "CurrentStats", "Range")
    local aoeColor = scope:UnitIndicatorColor({
        UnitData = scope:KeyOf(props.GameUnitData, "UnitData"),
        EquipmentData = scope:KeyOf(props.GameUnitData, "EquipmentData")
    })
    local aoeColorInfo = scope:KeyOf(Dependencies.Information.Items, aoeColor)

    return scope:RangeIndicator({
        Range = range,
        Color = scope:Fallback(scope:KeyOf(aoeColorInfo, "Color"), Colors.IndicatorBlue),
        Gradient = scope:KeyOf(aoeColorInfo, "Gradient"),
        Parent = props.GameUnit
    })
end
