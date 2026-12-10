local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    UnitTextProcessor = require(Package.Components.Base.SplitTextLabel.Processors.Units),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    EventRewards = require(Package.Components.Menu.EventView.Shared.EventRewards)
}

type Properties = {
    EventStates: EventProcessor.State,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return {
        Header = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Center,

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:StyledBlock({
                    Size = UDim2.fromOffset(320, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12),
                            PaddingTop = UDim.new(0, 24),
                            PaddingBottom = UDim.new(0, 24)
                        },
                        scope:SplitTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local unit = use(eventStates.Unit.Asset) or ""
                                return `Receive ${unit} for FREE just by participating!`
                            end),
                            TextSize = 22,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Processors = TextProcessors.Quest
                        })
                    },
                    Styling = scope:Output(eventStates.StyledFrame, scope, {
                        Gradient = eventStates.ActiveGradient
                    })
                })
            }
        }),
        Rewards = scope:Computed(function(use, scope: typeof(scope))
            if use(eventStates.HasRewardPreview) then
                return scope:EventRewards({
                    EventStates = eventStates,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    FillFromEnd = false,
                    LayoutOrder = 20
                })
            end
        end)
    }
end
