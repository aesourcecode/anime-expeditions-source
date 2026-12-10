local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription)
}

type Properties = StyledBlock.Properties & {
    EventStates: EventProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(560, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    Padding = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local eventStates = props.EventStates

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16)
            },
            scope:EventDescription(Utils.merge(props, {
                Size = UDim2.fromScale(1, 0)
            }))
        },
        Styling = scope:Output(eventStates.StyledFrame, scope, {
            BackgroundTransparency = props.BackgroundTransparency,
            StrokeTransparency = props.StrokeTransparency,
            Gradient = eventStates.ActiveGradient
        })
    }))
end
