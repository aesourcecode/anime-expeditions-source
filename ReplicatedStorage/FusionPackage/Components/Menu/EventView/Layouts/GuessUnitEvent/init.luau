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
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    DragonPrimaryText = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryText),
    DragonHighlight1Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight1Text),
    DragonHighlight2Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight2Text),
    DragonTextBanner = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTextBanner),
    SpeedLinesOverlay = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.SpeedLinesOverlay),
    DragonOutlinedLabel = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonOutlinedLabel),
    DragonShine = require(Package.Components.Effects.DragonShine),
    DragonPrimaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryButton),
    DragonSecondaryButton = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonSecondaryButton),
    DragonTag = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTag),
    DragonWishQuest = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonWishQuest),
    GuessUnitPrompt = require(Package.Components.Menu.EventView.Layouts.GuessUnitEvent.GuessUnitPrompt),
    GuessUnitDifficultyButton = require(
        Package.Components.Menu.EventView.Layouts.GuessUnitEvent.GuessUnitDifficultyButton
    )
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

    -- Functions
    local function onSelectDifficulty(difficulty: string)
        scope:GuessUnitPrompt({
            Difficulty = difficulty,
            EventStates = eventStates
        })
    end
    local function onRetryDifficulty(difficulty: string)
        Actions.FireEventReplica(peek(eventStates.EventId), "Retry", difficulty)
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
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 48),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Content = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 12),

                        [Children] = {
                            scope:DragonOutlinedLabel({
                                Text = eventStates.TimerText,
                                Icon = Images.Icons_26px.Clock
                            }),
                            Title = scope:StyledBlock({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,
                                ZIndex = -10,

                                Content = {
                                    scope:DragonHighlight1Text({
                                        Text = scope:Output(string.upper, eventStates.DisplayName),
                                        TextSize = 88,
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
                            scope:DragonTextBanner({
                                Position = UDim2.fromScale(0, 0.5),
                                AnchorPoint = Vector2.new(0, 0.5),
                                LayoutOrder = 30,

                                TextLabels = {
                                    {
                                        Text = "Who is that?! Correctly identify a series of",
                                        Component = "DragonPrimaryText"
                                    },
                                    {
                                        Text = "blacked-out units to earn various",
                                        Component = "DragonPrimaryText"
                                    },
                                    {
                                        Text = "Daily Rewards!",
                                        Component = "DragonHighlight2Text"
                                    }
                                }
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
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 48),
                LayoutOrder = 10,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:ForPairs(
                        { "Normal", "Hard" },
                        function(use, scope: typeof(scope), index: number, difficulty: string)
                            return index,
                                scope:GuessUnitDifficultyButton({
                                    Difficulty = difficulty,
                                    EventStates = eventStates,
                                    LayoutOrder = index,

                                    OnRetry = function()
                                        onRetryDifficulty(difficulty)
                                    end,

                                    [OnEvent("Activated")] = function()
                                        onSelectDifficulty(difficulty)
                                    end
                                })
                        end
                    )
                }
            }),
            Footer = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                LayoutOrder = 100,

                [Children] = {
                    scope:EventActions({
                        EventStates = eventStates,
                        Padding = UDim.new(0, -16),
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16),
                        ButtonComponent = Components.DragonPrimaryButton,
                        NotificationIconComponent = Components.DragonTag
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
            },
            scope:DirectionalSpecks({
                Gradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),
                Direction = -Vector2.yAxis,
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0
                    }),
                    25
                ),
                Count = 24,
                ClipsDescendants = true
            })
        },
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
