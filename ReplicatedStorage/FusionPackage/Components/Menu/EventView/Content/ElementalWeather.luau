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
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    ElementIcon = require(Package.Components.Icons.Element),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    ElementProcessor = require(Package.Components.Processors.Element),
    EventRewards = require(Package.Components.Menu.EventView.Shared.EventRewards),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription)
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

    local elementStates = scope:ElementProcessor({
        Element = scope:TKeyOf(eventStates.Info, { "Element" }, "Neutral")
    })
    local itemStates = scope:ItemProcessor({
        Asset = "EventCoin"
    })

    -- Styling
    local intro = scope:Intro(6)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return {
        Info = scope:StyledScrollingFrame({
            Size = UDim2.fromScale(1, 1),
            ScrollBarImageColor3 = scope:KeyOf(elementStates.Gradient, "Keypoints", 1, "Value"),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, 16),

            Content = {
                Description = scope:Computed(function(use, scope: typeof(scope))
                    if use(eventStates.HasDescriptions) then
                        return scope:EventDescription({
                            Size = UDim2.fromOffset(800, 0),
                            EventStates = eventStates,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                        })
                    end
                end),
                scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 128),
                    LayoutOrder = 10,

                    [Children] = {
                        Element = scope:StyledBlock({
                            Size = UDim2.fromOffset(320, 320),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16)
                                },
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "All enemies are weak against",
                                    TextSize = 22,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    TextWrapped = true,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                                }),
                                scope:GlowTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = elementStates.Element,
                                    TextSize = 48,
                                    TextGradient = eventStates.Gradient,
                                    GradientRotation = 90,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    TextWrapped = true,
                                    StrokeThickness = 5,
                                    LayoutOrder = 10
                                }),
                                scope:ElementIcon({
                                    Size = UDim2.fromOffset(128, 128),
                                    Element = elementStates.Element,
                                    LayoutOrder = 20,
                                    ZIndex = -10
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Applies to all non-competitive gamemodes!",
                                    TextSize = 22,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    TextWrapped = true,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    LayoutOrder = 30
                                })
                            },

                            Styling = scope:Output(eventStates.StyledFrame, scope, {
                                Gradient = eventStates.ActiveGradient
                            })
                        }),
                        Quests = scope:StyledBlock({
                            Size = UDim2.fromOffset(320, 320),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            LayoutOrder = 10,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16)
                                },
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "During this event, obtain",
                                    TextSize = 22,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    TextWrapped = true,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                                }),
                                scope:GlowTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = scope:Output(string.format, "%ss", itemStates.Name),
                                    TextSize = 48,
                                    TextGradient = itemStates.Gradient,
                                    GradientRotation = 90,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    TextWrapped = true,
                                    StrokeThickness = 5,
                                    LayoutOrder = 10
                                }),
                                scope:AssetIcon({
                                    Size = UDim2.fromOffset(128, 128),
                                    Asset = itemStates.Asset,
                                    Shining = true,
                                    LayoutOrder = 20
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "by completing the limited event quests!",
                                    TextSize = 22,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    TextWrapped = true,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    LayoutOrder = 30
                                })
                            },

                            Styling = scope:Output(eventStates.StyledFrame, scope, {
                                Gradient = eventStates.ActiveGradient
                            })
                        })
                    }
                })
            },
            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }
        })
    }
end
