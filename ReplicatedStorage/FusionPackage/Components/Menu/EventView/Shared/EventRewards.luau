local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local EventProcessor = require(Package.Components.Processors.Event)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Block = require(Package.Components.Base.Block),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase)
}

type Properties = Block.Properties & StyledTextLabel.Properties & {
    EventStates: EventProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0, 640, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    Padding = UDim.new(0, -4),
    FillFromEnd = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local eventStates = props.EventStates

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            Header = scope:Block({
                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Reward Preview",
                        TextSize = 22,
                        TextGradient = eventStates.ActiveGradient,
                        GradientRotation = 90,
                        TextTransparency = 0,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    })
                }
            }),
            scope:StyledVirtualScroller({
                Rewards = eventStates.RewardPreview,
                ScrollingDirection = Enum.ScrollingDirection.X,
                ScrollingFrameConstructor = Components.RewardScroller,
                FillFromEnd = props.FillFromEnd,
                LayoutOrder = 10
            })
        },
        Styling = scope:Output(eventStates.StyledFrame, scope, {
            Gradient = eventStates.ActiveGradient
        })
    }))
end
