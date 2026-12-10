local Fusion = require("@packages/Fusion")
local Children = Fusion.Children
local innerScope = Fusion.innerScope

export type Properties = {
    ApplyStrokeMode: Fusion.UsedAs<Enum.ApplyStrokeMode>?,
    BorderOffset: Fusion.UsedAs<UDim>?,
    BorderStrokePosition: Fusion.UsedAs<Enum.BorderStrokePosition>?,
    Color: Fusion.UsedAs<Color3>?,
    Enabled: Fusion.UsedAs<boolean>?,
    LineJoinMode: Fusion.UsedAs<Enum.LineJoinMode>?,
    StrokeSizingMode: Fusion.UsedAs<Enum.StrokeSizingMode>?,
    Thickness: Fusion.UsedAs<number>?,
    Transparency: Fusion.UsedAs<number>?,
    ZIndex: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)

    return scope:New "UIStroke" {
        ApplyStrokeMode = props.ApplyStrokeMode,
        BorderOffset = props.BorderOffset,
        BorderStrokePosition = props.BorderStrokePosition,
        Color = props.Color,
        Enabled = props.Enabled,
        LineJoinMode = props.LineJoinMode,
        StrokeSizingMode = props.StrokeSizingMode,
        Thickness = props.Thickness,
        Transparency = props.Transparency,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = props[Children]
    }
end
