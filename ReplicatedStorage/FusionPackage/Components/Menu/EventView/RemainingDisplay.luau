local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = StyledBlock.Properties & {
    EventStates: EventProcessor.State
}
local DefaultProperties = {
    Size = UDim2.fromOffset(640, 0),
    AutomaticSize = Enum.AutomaticSize.XY,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            scope:Icon_26px({
                Icon = Images.Icons_26px.Star,

                [Children] = scope:New "UIGradient" {
                    Color = eventStates.ActiveGradient,
                    Rotation = 90
                }
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = eventStates.RemainingText,
                TextSize = 22,
                TextGradient = eventStates.ActiveGradient,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local remainingProgress = use(eventStates.RemainingProgress) or 1
                    local maxProgress = use(eventStates.MaxProgress) or 1
                    return Utils.transparency(Utils.formatNumber(remainingProgress), 0)
                        .. ` / {Utils.formatNumber(maxProgress)}`
                end),
                TextSize = 24,
                TextTransparency = 0.5,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            })
        },
        Styling = {
            scope:Output(eventStates.StyledFrame, scope, {
                Gradient = eventStates.ActiveGradient,
                HasDecal = false
            })
        },

        [Children] = {}
    }))
end
