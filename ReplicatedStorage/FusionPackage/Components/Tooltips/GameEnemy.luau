local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    BackgroundStyling = require(Package.Components.Tooltips.Styling.Background),
    Header = require(Package.Components.Tooltips.Styling.Header),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Bar = require(Package.Components.Bar),
    Dots = require(Package.Components.Patterns.Dots),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    Enemy: Fusion.UsedAs<Model>?,

    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 16)
local GRADIENT = Colors.Gradients.BrightRed

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local humanoid = scope:ChildOf(props.Enemy, "Humanoid")
    local displayName = scope:Fallback(scope:PropertyOf(humanoid, "DisplayName"), scope:PropertyOf(props.Enemy, "Name"))

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromOffset(320, 0),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = scope:DeviceScale(0.8)
            },
            scope:New "UICorner" {
                CornerRadius = CORNER_RADIUS
            },
            Styling = scope:BackgroundStyling({
                Gradient = scope:ScrollingGradient({
                    ColorSequence = GRADIENT
                }),
                BackgroundTransparency = props.BackgroundTransparency
            }),
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Vertical,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 12)
            },
            Header = scope:Header({
                Title = displayName,
                Subtitle = "Enemy",
                Gradient = scope:ScrollingGradient({
                    ColorSequence = GRADIENT
                }),
                LayoutOrder = 1,
                ZIndex = -50
            }),

            props[Children],

            BottomPadding = scope:New "Frame" {
                Size = UDim2.fromOffset(0, 4),
                BackgroundTransparency = 1,
                LayoutOrder = 10000
            }
        }
    }
end
