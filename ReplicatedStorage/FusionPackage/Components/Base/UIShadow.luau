local Fusion = require("@packages/Fusion")
local Children = Fusion.Children
local innerScope = Fusion.innerScope

export type Properties = {
    BlurRadius: Fusion.UsedAs<UDim>?,
    Color: Fusion.UsedAs<Color3>?,
    Enabled: Fusion.UsedAs<boolean>?,
    Offset: Fusion.UsedAs<UDim2>?,
    Spread: Fusion.UsedAs<UDim2>?,
    Transparency: Fusion.UsedAs<number>?,
    ZIndex: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)

    return scope:New "UIShadow" {
        BlurRadius = props.BlurRadius,
        Color = props.Color,
        Enabled = props.Enabled,
        Offset = props.Offset,
        Spread = props.Spread,
        Transparency = props.Transparency,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = props[Children]
    }
end
