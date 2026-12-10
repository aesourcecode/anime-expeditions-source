local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnChange = Fusion.OnChange
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {}

export type Properties = Block.Properties & {
    CanvasPosition: Fusion.Value<Vector2>?,
    CanvasSize: Fusion.UsedAs<UDim2>?,
    AutomaticCanvasSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    ScrollBarThickness: Fusion.UsedAs<number>?,
    ScrollingEnabled: Fusion.UsedAs<boolean>?,
    ScrollingDirection: Fusion.UsedAs<Enum.ScrollingDirection>?,
    ScrollBarImageColor3: Fusion.UsedAs<Color3>?,
    ScrollBarImageTransparency: Fusion.UsedAs<number>?,
    HorizontalScrollBarInset: Fusion.UsedAs<Enum.ScrollBarInset>?,
    VerticalScrollBarInset: Fusion.UsedAs<Enum.ScrollBarInset>?,
    VerticalScrollBarPosition: Fusion.UsedAs<Enum.VerticalScrollBarPosition>?,
    ScrollBarInset: Fusion.UsedAs<UDim>?,
    UIScale: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    FillDirection = Enum.FillDirection.Vertical,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Top,
    HorizontalFlex = Enum.UIFlexAlignment.None,
    VerticalFlex = Enum.UIFlexAlignment.None,
    SortOrder = Enum.SortOrder.LayoutOrder,
    ScrollBarInset = UDim.new(0, 4),
    Padding = UDim.new(0, 4),
    Active = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:New "ScrollingFrame" {
        Name = props.Name,
        Size = props.Size or UDim2.new(),
        SizeConstraint = props.SizeConstraint,
        AutomaticSize = props.AutomaticSize,
        Position = props.Position,
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = props.BackgroundTransparency,
        BackgroundColor3 = props.BackgroundColor3,
        ClipsDescendants = props.ClipsDescendants,
        Interactable = props.Interactable,
        LayoutOrder = props.LayoutOrder,
        Visible = props.Visible,
        Active = props.Active,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        CanvasPosition = props.CanvasPosition,
        CanvasSize = props.CanvasSize,
        AutomaticCanvasSize = props.AutomaticCanvasSize,
        ScrollBarImageColor3 = props.ScrollBarImageColor3,
        ScrollBarImageTransparency = props.ScrollBarImageTransparency,
        ScrollBarThickness = props.ScrollBarThickness,
        ScrollingEnabled = props.ScrollingEnabled,
        ScrollingDirection = props.ScrollingDirection,
        HorizontalScrollBarInset = props.HorizontalScrollBarInset,
        VerticalScrollBarInset = props.VerticalScrollBarInset,
        VerticalScrollBarPosition = props.VerticalScrollBarPosition,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],
        [OnChange("CanvasPosition")] = props[OnChange("CanvasPosition")],
        [Out("AbsoluteSize")] = props[Out("AbsoluteSize")],

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = props.FillDirection,
                ItemLineAlignment = props.ItemLineAlignment,
                HorizontalAlignment = props.HorizontalAlignment,
                VerticalAlignment = props.VerticalAlignment,
                HorizontalFlex = props.HorizontalFlex,
                VerticalFlex = props.VerticalFlex,
                SortOrder = props.SortOrder,
                Padding = props.Padding,
                Wraps = props.Wraps,

                [Out("AbsoluteContentSize")] = props[Out("AbsoluteContentSize")]
            },

            props[Children]
        }
    }
end
