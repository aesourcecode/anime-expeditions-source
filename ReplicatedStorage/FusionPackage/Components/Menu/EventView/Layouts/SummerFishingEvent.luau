local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    VirtualRewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    RawModelViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.RawModel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    Flow = require(Package.Components.Effects.Flow),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    FishingProcessor = require(Package.Components.Fishing.FishingProcessor),
    FishingHUDProfile = require(Package.Components.Fishing.FishingHUDProfile),
    FishingCharacter = require(Package.Components.Fishing.FishingMenu.FishingCharacter)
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
    local fishingStates = scope:FishingProcessor()
    local fishingRod =
        scope:TKeyOf(fishingStates.FishingRodInventory, { fishingStates.EquippedRodID, "Asset" }, "NormalRod")

    -- Styling
    local intro = scope:Intro(6)
    local _osClock = scope:OsClock(false)
    local gradient = eventStates.Gradient
    local primaryColor = scope:KeyOf(gradient, "Keypoints", 2, "Value")
    local secondaryColor = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions
    local function openFishingMenu()
        Actions.ToggleMenu("Fishing", true)
    end

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(UDim.new(0, -64), UDim.new(0, 64), intro),
                PaddingBottom = UDim.new(0, 24),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
            },
            Header = scope:ThemedBlock({
                Size = UDim2.fromOffset(640, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                Padding = UDim.new(0, -2),

                Content = {
                    -- scope:FlowLabel { Text = eventStates.Label, TextSize = 28,
                    -- TextGradient = scope:Output(Utils.overlay,
                    -- eventStates.ActiveGradient), StrokeThickness = 4, GradientRotation =
                    -- 90, TextXAlignment = Enum.TextXAlignment.Right, HorizontalAlignment =
                    -- Enum.HorizontalAlignment.Right, FontFace =
                    -- Font.fromName("Montserrat", Enum.FontWeight.ExtraBold), LayoutOrder =
                    -- 20, },
                    scope:StyledBlock({
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, -24),
                        LayoutOrder = 10,
                        ZIndex = -10,

                        Content = {
                            scope:FlowLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = eventStates.DisplayName,
                                TextSize = 64,
                                TextGradient = eventStates.Gradient,
                                GradientRotation = 90,
                                StrokeThickness = 5,
                                ShadowOffset = Vector2.new(0, 4),
                                LayoutOrder = 10,

                                [Children] = scope:Sizeless({
                                    [Children] = {
                                        -- scope:SparkleDecal { Position =
                                        -- UDim2.fromScale(0, 0.5), AnchorPoint =
                                        -- Vector2.new(1, 0.5), MirrorYAxis = true,

                                        --  [Children] = scope:New "UIGradient" { Color =
                                        --  scope:Output(Utils.overlay,
                                        --  eventStates.Gradient), Rotation = 90, }, },
                                        --  scope:SparkleDecal { Position =
                                        --  UDim2.fromScale(1, 0.5), AnchorPoint =
                                        --  Vector2.new(0, 0.5), MirrorXAxis = true,
                                        --  MirrorYAxis = true,

                                        --  [Children] = scope:New "UIGradient" { Color =
                                        --  scope:Output(Utils.overlay,
                                        --  eventStates.Gradient), Rotation = 90, }, },
                                    }
                                })
                            })
                        }
                    }),
                    TimerPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 12),
                        LayoutOrder = 5
                    },
                    Timer = scope:EventTimer({
                        EventStates = eventStates
                    }),
                    DescriptionPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 16),
                        LayoutOrder = 25
                    },
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(eventStates.HasDescriptions) then
                            return scope:StyledEventDescription({
                                Size = UDim2.fromScale(1, 0),
                                EventStates = eventStates,
                                BackgroundTransparency = 0.25,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                LayoutOrder = 30
                            })
                        end
                    end)
                },
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 24),
                LayoutOrder = 10,
                ZIndex = 10,

                [Children] = {
                    scope:ThemedBlock({
                        Theme = "Ink",

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = UDim.new(0, 16),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:FishingHUDProfile({
                                FishingStates = fishingStates,
                                VerticalAlignment = Enum.VerticalAlignment.Center
                            })
                        }
                    })
                }
            }),
            Actions = scope:EventActions({
                EventStates = eventStates,
                BackgroundTransparency = 0.25,
                ButtonTheme = "Fishing",
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                LayoutOrder = 100,

                Content = {
                    FishingMenu = scope:PrimaryButton({
                        Size = UDim2.fromOffset(320, 72),
                        Text = "Fishing Menu",
                        TextSize = 24,
                        Gradient = Colors.Gradients.SummerBlue,
                        Theme = "Fishing",
                        LayoutOrder = 1000,
                        ZIndex = 10,

                        [OnEvent("Activated")] = openFishingMenu
                    })
                }
            })
        },
        Styling = {
            scope:Flow({
                Size = UDim2.fromScale(1, 0.6),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.new(0.5, 0.75),
                Rotation = 15,
                Velocity = -0.1,
                Length = 1.5,
                Transparency = 0.25,
                Color = primaryColor
            }),
            scope:Flow({
                Size = UDim2.fromScale(1, 0.6),
                Position = UDim2.fromScale(1, 1),
                AnchorPoint = Vector2.new(0.5, 0.75),
                Rotation = -15,
                Velocity = 0.1,
                Length = 1.5,
                Transparency = 0.25,
                Color = primaryColor
            }),
            scope:Flow({
                Size = UDim2.fromScale(1, 0.5),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.new(0.5, 0.75),
                Rotation = 30,
                Velocity = -0.25,
                Length = 1,
                Transparency = 0.5,
                Color = secondaryColor
            }),
            scope:Flow({
                Size = UDim2.fromScale(1, 0.5),
                Position = UDim2.fromScale(1, 1),
                AnchorPoint = Vector2.new(0.5, 0.75),
                Rotation = -30,
                Velocity = 0.25,
                Length = 1,
                Transparency = 0.5,
                Color = secondaryColor
            }),
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0,
                ZIndex = 10,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.75, 1),
                        NumberSequenceKeypoint.new(1, 0)
                    }),
                    Rotation = 90
                }
            },
            CharacterPreview = scope:RawModelViewportModel({
                Size = UDim2.fromOffset(640, 640),
                Position = UDim2.fromScale(0.25, 0.6),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Distance = 4,
                Model = scope:FishingCharacter({
                    FishingRod = fishingRod,
                    OutlineTransparency = 1
                }),
                FillColor = secondaryColor,
                FillTransparency = intro,
                OutlineColor = secondaryColor,
                OutlineTransparency = 0
            })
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
