local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    ChainDecal = require(Package.Components.Decals.Chain),
    PaperDecal = require(Package.Components.Decals.Paper),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    Shine = require(Package.Components.Effects.Shine),
    DragonShine = require(Package.Components.Effects.DragonShine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventRewards = require(Package.Components.Menu.EventView.Shared.EventRewards),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    DragonOutlinedLabel = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonOutlinedLabel),
    WhoAmIEntryButton = require(Package.Components.Menu.EventView.Layouts.WhoAmIEvent.WhoAmIEntryButton),
    DragonTag = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTag),
    WhoAmIPrompt = require(Package.Components.Menu.EventView.Layouts.WhoAmIEvent.WhoAmIPrompt)
}

type Properties = {
    EventStates: EventProcessor.State,
    Content: Fusion.Child?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- States
    local _osTime = scope:ServerTime()

    -- Styling
    local intro = scope:Intro(6)
    local primaryColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 1, "Value")
    local secondaryColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value")

    -- Functions
    local function onStartGame()
        local eventId = peek(eventStates.EventId)
        local possibleUnits: { string }, hints: { string } = Actions.RequestEventReplica(scope, eventId, "StartGame")
        if not possibleUnits or not hints then
            return
        end

        scope:WhoAmIPrompt({
            Hints = hints,
            PossibleUnits = possibleUnits,
            EventStates = eventStates
        })
    end
    local function onRetry()
        Actions.FireEventReplica(peek(eventStates.EventId), "Retry")
    end

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 48),
        LayoutOrder = 10,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 12), true),
                PaddingBottom = UDim.new(0, 24),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = UDim.new(0, 48)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 48),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = scope:Lerp(UDim.new(0, 80), UDim.new(0, 12), intro)
                    },
                    Content = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 12),

                        [Children] = {
                            scope:DragonOutlinedLabel({
                                Text = eventStates.TimerText,
                                Icon = Images.Icons_26px.Clock,
                                BackgroundColor3 = secondaryColor
                            }),
                            Title = scope:StyledBlock({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,
                                ZIndex = -10,

                                Content = {
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = eventStates.DisplayName,
                                        TextSize = 72,
                                        TextGradient = Colors.Gradients.White,
                                        ZIndex = 10
                                    })
                                },
                                Styling = scope:DragonShine({
                                    Size = UDim2.new(1, 0, 0, 240),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    ImageTransparency = 0.5,
                                    ImageColor3 = primaryColor
                                })
                            }),
                            scope:StyledEventDescription({
                                EventStates = eventStates,
                                TextTransparency = 0,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                LayoutOrder = 30
                            })
                        }
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 48),
                LayoutOrder = 10,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = scope:Lerp(UDim.new(0, 160), UDim.new(0, 32), intro)
                    },
                    FeaturedUnit = scope:ViewportModel({
                        Size = UDim2.fromOffset(640, 640),
                        Model = eventStates.Model,
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local rotation = use(eventStates.ModelRotation) or 0
                            local intro = use(intro)
                            local introRotation = (1 - intro) * 1.5
                            return CFrame.new(0, -0.5, 0) * CFrame.fromOrientation(0, rotation + introRotation, 0)
                        end),
                        OutlineColor = primaryColor,
                        OutlineTransparency = 0,
                        FillColor = Colors.Black,
                        FillTransparency = 0,
                        Distance = scope:Lerp(7.5, 4.5, intro),
                        LayoutOrder = 10
                    })
                }
            }),
            SubFooter = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, 24),
                LayoutOrder = 90,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingRight = scope:Lerp(UDim.new(0, 240), UDim.new(), intro)
                    },
                    scope:EventRewards({
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        EventStates = eventStates
                    }),
                    ProgressDisplay = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.ProgressDisplay) == "Progress" then
                            return scope:ProgressDisplay(Utils.merge(props, {
                                Size = UDim2.fromOffset(640, 20)
                            }))
                        end
                    end),
                    RemainingDisplay = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.ProgressDisplay) == "Remaining" then
                            return scope:RemainingDisplay(Utils.merge(props, {
                                Size = UDim2.fromOffset(640, 0)
                            }))
                        end
                    end)
                }
            }),
            Footer = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, 12),
                LayoutOrder = 90,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingRight = scope:Lerp(UDim.new(0, 320), UDim.new(), intro)
                    },
                    scope:EventActions({
                        EventStates = eventStates,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        LayoutOrder = 100,

                        Content = {
                            scope:WhoAmIEntryButton({
                                EventStates = eventStates,
                                LayoutOrder = 100,

                                OnRetry = onRetry,
                                [OnEvent("Activated")] = onStartGame
                            })
                        }
                    })
                }
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.75,
                ZIndex = 10
            }
        },
        Overlay = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = intro,
                ZIndex = 10
            }
            -- scope:DirectionalSpecks { Gradient = scope:Output(Utils.overlay,
            -- eventStates.ActiveGradient), Direction = -Vector2.yAxis, Transparency =
            -- scope:Spring(scope:Switch(eventStates.IsActive) { [false] = 1, [true] = 0,
            -- }, 25), Count = 24, ClipsDescendants = true, },
        },
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
