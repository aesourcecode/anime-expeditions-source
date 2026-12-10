local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
local Components = {
    UnitIndicatorColor = require(Package.Components.Processors.UnitIndicatorColor),
    HitboxIndicator = require(Package.Components.Game.HitboxIndicator)
}

type Properties = {
    UnitStates: UnitStatsProcessor.State?,
    TargetPosition: Fusion.UsedAs<Vector3?>,
    Color: Fusion.UsedAs<Color3>?,
    Parent: Fusion.UsedAs<Model>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates

    local aoeColor = scope:UnitIndicatorColor({
        UnitData = unitStates.UnitData,
        EquipmentData = unitStates.EquipmentData
    })
    local aoeColorInfo = scope:KeyOf(Dependencies.Information.Items, aoeColor)

    return scope:HitboxIndicator({
        Range = unitStates.Range,
        Size = unitStates.HitboxSize,
        Type = unitStates.HitboxType,
        TargetPosition = props.TargetPosition,
        Color = scope:KeyOf(aoeColorInfo, "Color"),
        Gradient = scope:Fallback(scope:Output(ColorSequence.new, props.Color), scope:KeyOf(aoeColorInfo, "Gradient")),
        UseFallback = true,
        Parent = props.Parent
    })
end
