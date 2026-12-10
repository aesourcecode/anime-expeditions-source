local Fusion = require("@packages/Fusion")
local Children = Fusion.Children
local innerScope = Fusion.innerScope

type Properties = {
    Name: Fusion.UsedAs<string>?,
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    ClipsDescendants: Fusion.UsedAs<boolean>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    ZIndex: Fusion.UsedAs<number>?,

    FillDirection: Fusion.UsedAs<Enum.FillDirection>?,
    HorizontalAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    VerticalAlignment: Fusion.UsedAs<Enum.VerticalAlignment>?,
    SortOrder: Fusion.UsedAs<Enum.SortOrder>?,
    Padding: Fusion.UsedAs<UDim>?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)

    return scope:New "Folder" {
        [Children] = scope:New "Frame" {
            Name = props.Name,
            Size = props.Size or UDim2.fromScale(1, 1),
            Position = UDim2.fromScale(1, 1),
            AnchorPoint = Vector2.one,
            BackgroundTransparency = props.BackgroundTransparency or 1,
            BackgroundColor3 = props.BackgroundColor3,
            ClipsDescendants = props.ClipsDescendants,
            LayoutOrder = props.LayoutOrder,
            ZIndex = props.ZIndex,

            [Children] = props[Children]
        }
    }
end
