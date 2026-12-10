local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    UnitIndicatorColor = require(Package.Components.Processors.UnitIndicatorColor),
    HitboxIndicator = require(Package.Components.Game.HitboxIndicator),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
}

type Properties = {
    GameUnit: Fusion.UsedAs<Model?>,
    GameUnitData: Fusion.UsedAs<{}?>,
    TargetPosition: Fusion.UsedAs<Vector3?>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local targetPosition = scope:KeyOf(props.GameUnitData, "TargetPosition")
    local range = scope:KeyOf(props.GameUnitData, "CurrentStats", "Range")
    -- A kit can show another hitbox than its stats' (Unit.SetHitboxIndicatorOverride)
    local hitboxOverride = scope:KeyOf(props.GameUnitData, "HitboxIndicatorOverride")
    -- Or the skill its stats panel shows (Unit.SetShownSkill)
    local shownSkill = scope:KeyOf(props.GameUnitData, "ShownSkill")
    local hitboxSize = scope:Fallback(
        scope:KeyOf(hitboxOverride, "HitboxSize"),
        scope:Fallback(
            scope:KeyOf(shownSkill, "HitboxSize"),
            scope:KeyOf(props.GameUnitData, "CurrentStats", "HitboxSize")
        )
    )
    local hitboxType = scope:Fallback(
        scope:KeyOf(hitboxOverride, "HitboxType"),
        scope:Fallback(
            scope:KeyOf(shownSkill, "HitboxType"),
            scope:KeyOf(props.GameUnitData, "CurrentStats", "HitboxType")
        )
    )
    local aoeColor = scope:UnitIndicatorColor({
        UnitData = scope:KeyOf(props.GameUnitData, "UnitData"),
        EquipmentData = scope:KeyOf(props.GameUnitData, "EquipmentData")
    })
    local aoeColorInfo = scope:KeyOf(Dependencies.Information.Items, aoeColor)

    return scope:HitboxIndicator({
        TargetPosition = scope:Fallback(props.TargetPosition, targetPosition),
        Range = range,
        Size = hitboxSize,
        Type = hitboxType,
        Parent = props.GameUnit,
        Color = scope:Fallback(scope:KeyOf(aoeColorInfo, "Color"), Colors.IndicatorBlue),
        Gradient = scope:KeyOf(aoeColorInfo, "Gradient")
    })
end
