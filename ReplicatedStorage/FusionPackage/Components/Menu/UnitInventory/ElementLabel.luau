local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ElementIcon = require(Package.Components.Icons.Element),
    ElementProcessor = require(Package.Components.Processors.Element),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {
    Element: Fusion.UsedAs<string?>,
    TextSize: Fusion.UsedAs<number>?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local elementStates = scope:ElementProcessor(props)

    return scope:Block({
        Size = props.Size or UDim2.new(1, 0, 0, 32),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = 1,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 4),
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:ElementIcon({
                Size = UDim2.fromOffset(36, 36),
                Element = props.Element,
                HasTooltip = true
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Element,
                TextSize = props.TextSize or 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = elementStates.Gradient
                }),
                GradientRotation = 0,
                LayoutOrder = 10
            })
        }
    })
end
