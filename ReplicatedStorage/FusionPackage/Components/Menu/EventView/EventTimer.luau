local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = {
    EventStates: EventProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    TextSize: Fusion.UsedAs<number>?,
    FontFace: Fusion.UsedAs<Font>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8),
    TextSize = 22,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local eventStates = props.EventStates

    return scope:StyledBlock({
        AutomaticSize = Enum.AutomaticSize.XY,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 6),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 6),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            scope:Icon_26px({
                Icon = Images.Icons_26px.Clock
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = eventStates.TimerText,
                TextSize = props.TextSize,
                FontFace = props.FontFace,
                LayoutOrder = 10
            })
        },
        Styling = scope:Output(eventStates.StyledFrame, scope, {
            Gradient = scope:Fallback(props.Gradient, eventStates.ActiveGradient),
            HasDecal = false
        })
    })
end
