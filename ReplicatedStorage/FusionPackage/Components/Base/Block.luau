local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Position: Fusion.UsedAs<UDim2>?,
    Rotation: Fusion.UsedAs<number>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    ClipsDescendants: Fusion.UsedAs<boolean>?,
    Interactable: Fusion.UsedAs<boolean>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    Visible: Fusion.UsedAs<boolean>?,
    ZIndex: Fusion.UsedAs<number>?,
    Active: Fusion.UsedAs<boolean>?,

    FillDirection: Fusion.UsedAs<Enum.FillDirection>?,
    ItemLineAlignment: Fusion.UsedAs<Enum.ItemLineAlignment>?,
    HorizontalAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    VerticalAlignment: Fusion.UsedAs<Enum.VerticalAlignment>?,
    HorizontalFlex: Fusion.UsedAs<Enum.UIFlexAlignment>?,
    VerticalFlex: Fusion.UsedAs<Enum.UIFlexAlignment>?,
    SortOrder: Fusion.UsedAs<Enum.SortOrder>?,
    Padding: Fusion.UsedAs<UDim>?,
    Wraps: Fusion.UsedAs<boolean>?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)

    return scope:New "Frame" {
        Name = props.Name,
        Size = props.Size or UDim2.new(),
        SizeConstraint = props.SizeConstraint,
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.XY,
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = props.BackgroundTransparency or 1,
        BackgroundColor3 = props.BackgroundColor3,
        ClipsDescendants = props.ClipsDescendants,
        Interactable = props.Interactable,
        LayoutOrder = props.LayoutOrder,
        Visible = props.Visible,
        Active = props.Active,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Out("AbsoluteSize")] = props[Out("AbsoluteSize")],
        [Out("AbsolutePosition")] = props[Out("AbsolutePosition")],
        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],
        [Keys.Parallax] = props[Keys.Parallax],

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = props.FillDirection or Enum.FillDirection.Vertical,
                ItemLineAlignment = props.ItemLineAlignment,
                HorizontalAlignment = props.HorizontalAlignment or Enum.HorizontalAlignment.Left,
                VerticalAlignment = props.VerticalAlignment or Enum.VerticalAlignment.Top,
                HorizontalFlex = props.HorizontalFlex or Enum.UIFlexAlignment.None,
                VerticalFlex = props.VerticalFlex or Enum.UIFlexAlignment.None,
                SortOrder = props.SortOrder or Enum.SortOrder.LayoutOrder,
                Padding = props.Padding or UDim.new(),
                Wraps = props.Wraps,

                [Out("AbsoluteContentSize")] = props[Out("AbsoluteContentSize")]
            },

            props[Children]
        }
    }
end
