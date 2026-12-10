local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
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
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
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
        Rewards = scope:Computed(function(use, scope: typeof(scope))
            if use(eventStates.HasRewardPreview) then
                return scope:EventRewards({
                    EventStates = eventStates,
                    LayoutOrder = 20
                })
            end
        end),
        Effects = scope:Computed(function(use, scope: typeof(scope))
            if use(eventStates.HasEffects) then
                return scope:StyledBlock({
                    Size = UDim2.new(0, 640, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    Padding = UDim.new(0, 4),
                    LayoutOrder = 10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 16),
                            PaddingLeft = UDim.new(0, 16),
                            PaddingRight = UDim.new(0, 16)
                        },
                        Header = scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = "Event Buff",
                            TextSize = 22,
                            TextGradient = eventStates.ActiveGradient,
                            GradientRotation = 90,
                            TextTransparency = 0,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Right,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        }),
                        Text = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 10,

                            [Children] = scope:ForPairs(
                                eventStates.EffectKeys,
                                function(use, scope: typeof(scope), index: number)
                                    local info = scope:KeyOf(eventStates.Effects, index)
                                    local text = scope:KeyOf(info, "Text")
                                    local item = scope:KeyOf(info, "Item")
                                    local hasItem = scope:IsValid(item)

                                    return index,
                                        scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 6),
                                            LayoutOrder = index,

                                            [Children] = {
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = text,
                                                    TextSize = 20,
                                                    TextTransparency = 0.15,
                                                    TextWrapped = true,
                                                    TextXAlignment = Enum.TextXAlignment.Right,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                                }),
                                                Item = scope:Computed(function(use, scope: typeof(scope))
                                                    if use(hasItem) then
                                                        return scope:Asset({
                                                            Size = UDim2.fromOffset(56, 56),
                                                            Asset = item,
                                                            HasTooltip = true,
                                                            LayoutOrder = 10
                                                        })
                                                    end
                                                end)
                                            }
                                        })
                                end
                            )
                        })
                    },
                    Styling = scope:Output(eventStates.StyledFrame, scope, {
                        Gradient = eventStates.ActiveGradient,
                        HasDecal = scope:Not(eventStates.HasRewardPreview)
                    })
                })
            end
        end)
    }
end
