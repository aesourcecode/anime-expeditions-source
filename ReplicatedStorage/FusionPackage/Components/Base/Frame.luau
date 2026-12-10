local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    SizeConstraint: Fusion.UsedAs<Enum.SizeConstraint>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Position: Fusion.UsedAs<UDim2>?,
    Rotation: Fusion.UsedAs<number>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    ClipsDescendants: Fusion.UsedAs<boolean>?,
    Interactable: Fusion.UsedAs<boolean>?,
    InputSink: Fusion.UsedAs<Enum.InputSink>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    Visible: Fusion.UsedAs<boolean>?,
    ZIndex: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)

    return scope:New "Frame" {
        Size = props.Size or UDim2.new(),
        SizeConstraint = props.SizeConstraint,
        AutomaticSize = props.AutomaticSize,
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = props.BackgroundTransparency or 1,
        BackgroundColor3 = props.BackgroundColor3,
        ClipsDescendants = props.ClipsDescendants,
        InputSink = props.InputSink,
        Interactable = props.Interactable,
        LayoutOrder = props.LayoutOrder,
        Visible = props.Visible,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],
        [Keys.Parallax] = props[Keys.Parallax],

        [Out("AbsoluteSize")] = props[Out("AbsoluteSize")],
        [Out("AbsolutePosition")] = props[Out("AbsolutePosition")],

        [Children] = props[Children]
    }
end
