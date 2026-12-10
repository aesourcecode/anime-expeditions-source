local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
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
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    EventProcessor = require(Package.Components.Processors.Event)
}

type Properties = EventProcessor.Properties & StyledBlock.Properties & {
    EventStates: EventProcessor.State?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    DateFormat: string?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 80),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 32),
    CornerRadius = UDim.new(0, 8),
    DateFormat = "%b %d, %I:%M %p"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local eventStates: EventProcessor.State = props.EventStates or scope:EventProcessor(props)

    -- Styling
    local _intro = scope:Intro(12)

    -- Functions

    return scope:StyledBlock(Utils.merge(
        props,
        {
            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 36),
                    PaddingRight = UDim.new(0, 32),
                    PaddingTop = UDim.new(0, 32),
                    PaddingBottom = UDim.new(0, 32)
                },
                scope:Block({
                    VerticalAlignment = Enum.VerticalAlignment.Center,

                    [Children] = {
                        scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = eventStates.Label,
                            TextSize = 20,
                            TextGradient = eventStates.ActiveGradient,
                            GradientRotation = 90,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        }),
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = eventStates.DisplayName,
                            TextSize = 28,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            LayoutOrder = 10
                        }),
                        Dates = scope:Computed(function(use, scope: typeof(scope))
                            if use(eventStates.IsTimedEvent) then
                                return scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local startTime = use(eventStates.StartTime)
                                        local endTime = use(eventStates.EndTime)
                                        local isPermanent = use(eventStates.IsPermanent)

                                        if startTime or endTime then
                                            local startText = if startTime
                                                then os.date(props.DateFormat, startTime)
                                                else "Now"
                                            local endText = if endTime
                                                then os.date(props.DateFormat, endTime)
                                                elseif isPermanent then "Permanent"
                                                else "TBA"
                                            return `{startText} - {endText}`
                                        end
                                        if isPermanent then
                                            return "Permanent"
                                        end
                                    end),
                                    TextSize = 18,
                                    TextTransparency = 0.25,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    LayoutOrder = 20
                                })
                            end
                        end),
                        scope:New "Frame" {
                            Size = UDim2.fromOffset(0, 12),
                            LayoutOrder = 25
                        },
                        scope:StyledBlock({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 4),
                            LayoutOrder = 30,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 8),
                                    PaddingRight = UDim.new(0, 48),
                                    PaddingTop = UDim.new(0, 4),
                                    PaddingBottom = UDim.new(0, 4)
                                },
                                scope:Icon_26px({
                                    Size = UDim2.fromOffset(20, 20),
                                    Icon = Images.Icons_26px.Clock,
                                    ImageTransparency = 0.25
                                }),
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = eventStates.TimerText,
                                    TextSize = 18,
                                    TextTransparency = 0.25,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    LayoutOrder = 10
                                })
                            },
                            Styling = {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.Black,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(0, 6)
                                        },
                                        scope:New "UIGradient" {
                                            Transparency = NumberSequence.new(0, 1)
                                        }
                                    }
                                },
                                scope:Stroke({
                                    Thickness = 2,
                                    Color = Colors.White,
                                    Transparency = 0.75,
                                    CornerRadius = UDim.new(0, 6),

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Color = eventStates.ActiveGradient,
                                            Transparency = NumberSequence.new(0, 1)
                                        }
                                    }
                                })
                            }
                        })
                    }
                }),
                Rewards = scope:Computed(function(use, scope: typeof(scope))
                    if use(eventStates.HasRewardPreview) then
                        return scope:New "Frame" {
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            BackgroundTransparency = 1,
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:New "UISizeConstraint" {
                                    MaxSize = Vector2.new(640, math.huge)
                                },
                                scope:BlackVirtualScroller({
                                    ItemHeight = 88,
                                    Rewards = eventStates.RewardPreview,
                                    SlotSize = 96,
                                    ScrollingDirection = Enum.ScrollingDirection.X,
                                    ScrollingFrameConstructor = Components.RewardScroller,
                                    LayoutOrder = 10
                                })
                            }
                        }
                    end
                end)
            },
            Styling = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 6),
                    PaddingRight = UDim.new(0, 6),
                    PaddingTop = UDim.new(0, 6),
                    PaddingBottom = UDim.new(0, 6)
                },
                scope:RoundFrame({
                    Size = UDim2.new(0, 12, 1, 0),
                    BackgroundColor3 = Colors.White,
                    BackgroundTransparency = 0.5,
                    CornerRadius = props.CornerRadius,
                    CornerPosition = Vector2.new(0, 0.5),

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = eventStates.ActiveGradient,
                            Rotation = 90
                        }
                    }
                }),
                Fill = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.Black,
                    ZIndex = -25,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }
                },
                MapPreview = scope:New "ImageLabel" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Image = scope:Fallback(eventStates.BackgroundImage, ""),
                    ImageTransparency = 0.5,
                    ScaleType = Enum.ScaleType.Crop,
                    ZIndex = -24,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        },
                        scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0)
                        }
                    }
                },
                scope:ShineDecal({
                    Size = UDim2.new(0, 320, 1, 0),
                    ImageTransparency = 0.5,

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = eventStates.ActiveGradient,
                            Transparency = NumberSequence.new(0, 1)
                        },
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }
                }),
                Gradient = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 0.5,
                    ZIndex = -20,

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = eventStates.ActiveGradient,
                            Transparency = NumberSequence.new(1, 0)
                        },
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }
                },
                scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Color = Colors.Black,
                    CornerRadius = props.CornerRadius,
                    ZIndex = 10
                }),
                scope:Stroke({
                    Thickness = 2,
                    Inset = 4,
                    Color = Colors.White,
                    Transparency = 0.5,
                    CornerRadius = props.CornerRadius,
                    ZIndex = 10,

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = eventStates.ActiveGradient,
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.5, 0.75),
                                NumberSequenceKeypoint.new(1, 0)
                            })
                        }
                    }
                })
            }
        } :: Properties
    ))
end
