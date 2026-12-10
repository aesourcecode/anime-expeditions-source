local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    ChainDecal = require(Package.Components.Decals.Chain),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions)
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
    local osTime = scope:ServerTime()
    local rerollCost = scope:Computed(function(use)
        local eventInfo = use(eventStates.Info) or {}
        if eventInfo.GetBountyRerollCost then
            return eventInfo:GetBountyRerollCost()
        end
        return 0
    end)
    local questCategory = scope:KeyOf(eventStates.QuestCategories, 1)
    local resetTime = scope:KeyOf(Dependencies.Quests, "Categories", questCategory, "ResetTime")

    -- Styling
    local intro = scope:Intro(6)
    local _delayIntro = scope:Intro(6, nil, 0.25)
    local primaryColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value")

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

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
                PaddingLeft = UDim.new(0, 24),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 24), true)
            },
            Header = scope:StyledBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 24),
                        PaddingBottom = UDim.new(0, 24),
                        PaddingLeft = UDim.new(0, 32),
                        PaddingRight = UDim.new(0, 32)
                    },
                    Title = scope:Block({
                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = eventStates.DisplayName,
                                TextSize = 48,
                                TextGradient = scope:Output(Utils.overlay, eventStates.Gradient),
                                TextXAlignment = Enum.TextXAlignment.Center,
                                LayoutOrder = 10,
                                ZIndex = 10
                            }),
                            Timer = scope:EventTimer({
                                EventStates = eventStates,
                                LayoutOrder = 20
                            })
                        }
                    }),
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if not use(eventStates.HasDescriptions) then
                            return
                        end

                        return scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill,
                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                },
                                scope:New "UISizeConstraint" {
                                    MaxSize = Vector2.new(640, math.huge)
                                },
                                scope:ThemedBlock({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Theme = "QuestPaper",

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 24),
                                            PaddingBottom = UDim.new(0, 24),
                                            PaddingLeft = UDim.new(0, 32),
                                            PaddingRight = UDim.new(0, 32)
                                        },
                                        scope:StyledScrollingFrame({
                                            Size = UDim2.fromScale(1, 1),
                                            ScrollBarImageColor3 = primaryColor,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,

                                            Content = {
                                                scope:EventDescription({
                                                    EventStates = eventStates,
                                                    TextSize = 18,
                                                    TextTransparency = 0,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    LayoutOrder = 30
                                                })
                                            }
                                        })
                                    }
                                })
                            }
                        })
                    end),
                    RerollInfo = scope:Computed(function(use, scope: typeof(scope))
                        if (use(rerollCost) or 0) <= 0 then
                            return
                        end

                        return scope:Block({
                            Size = UDim2.fromOffset(220, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            LayoutOrder = 20,

                            [Children] = {
                                scope:ThemedBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 8),
                                    Theme = "QuestPaper",

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 24),
                                            PaddingBottom = UDim.new(0, 24),
                                            PaddingLeft = UDim.new(0, 32),
                                            PaddingRight = UDim.new(0, 32)
                                        },
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = scope:Computed(function(use)
                                                local rerollCost = use(rerollCost) or 0
                                                local formattedCost = Utils.formatNumber(rerollCost)
                                                return `Reroll any bounty for {formattedCost} Gold!`
                                            end),
                                            TextSize = 18,
                                            TextTransparency = 0,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            TextWrapped = true
                                        }),
                                        scope:CurrencyDisplay({
                                            Size = UDim2.fromOffset(0, 36),
                                            Currency = "Gold",
                                            BackgroundTransparency = 0.25,
                                            LayoutOrder = 10
                                        })
                                    },
                                    [Children] = {
                                        scope:New "UISizeConstraint" {
                                            MaxSize = Vector2.new(640, math.huge)
                                        }
                                    }
                                })
                            }
                        })
                    end),
                    Progress = scope:ThemedBlock({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        LayoutOrder = 50,
                        Theme = "QuestPaper",

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 24),
                                PaddingBottom = UDim.new(0, 24),
                                PaddingLeft = UDim.new(0, 48),
                                PaddingRight = UDim.new(0, 48)
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Fallback(scope:KeyOf(eventStates.Info, "ProgressText"), "Bounties Left"),
                                TextSize = 18,
                                StrokeTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 10,
                                ZIndex = 10
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local remainingProgress = use(eventStates.RemainingProgress) or 1
                                    local maxProgress = use(eventStates.MaxProgress) or 1
                                    return Utils.transparency(Utils.formatNumber(remainingProgress), 0)
                                        .. ` / {Utils.formatNumber(maxProgress)}`
                                end),
                                TextSize = 36,
                                TextGradient = scope:Output(Utils.overlay, eventStates.Gradient),
                                TextXAlignment = Enum.TextXAlignment.Center,
                                LayoutOrder = 10,
                                ZIndex = 10
                            })
                        },
                        Overlay = scope:StyledBlock({
                            Position = UDim2.fromScale(0.5, 1),
                            AnchorPoint = Vector2.new(0.5, 0.5),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 8),
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12)
                                },
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local osTime = use(osTime) or os.time()
                                        local resetTime = use(resetTime) or 24 * 60 * 60
                                        local timeLeft = resetTime - osTime % resetTime
                                        local formattedTime = Utils.formatTimeHMS(timeLeft)
                                        return `Resets in {formattedTime}`
                                    end),
                                    TextSize = 20,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                    LayoutOrder = 10,
                                    ZIndex = 10
                                })
                            },
                            Styling = scope:Output(eventStates.StyledFrame, scope)
                        })
                    })
                },

                Styling = {
                    scope:Output(eventStates.StyledFrame, scope),

                    scope:ChainDecal({
                        Size = UDim2.fromOffset(48, 640),
                        Position = UDim2.fromScale(0.1, 0),
                        AnchorPoint = Vector2.new(0.5, 1),
                        ZIndex = -10000
                    }),
                    scope:ChainDecal({
                        Size = UDim2.fromOffset(48, 640),
                        Position = UDim2.fromScale(0.9, 0),
                        AnchorPoint = Vector2.new(0.5, 1),
                        ZIndex = -10000
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    props.Content
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasFooter) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingRight = scope:Lerp(UDim.new(0, 240), UDim.new(), intro)
                            },
                            scope:EventActions({
                                EventStates = eventStates
                            })
                        }
                    })
                end
            end)
        },
        Styling = {
            Model = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasModel) then
                    return scope:ViewportModel({
                        Size = UDim2.fromOffset(640, 640),
                        Position = UDim2.fromScale(0.2, 0.6),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Model = eventStates.Model,
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local intro = use(intro)
                            local yPos = (1 - intro) * -1
                            local introRotation = (1 - intro) * 1
                            local rotation = CFrame.fromOrientation(0, 0.5 + introRotation, 0)
                            return CFrame.new(0, yPos, 0) * rotation
                        end),
                        OutlineColor = primaryColor,
                        OutlineTransparency = 0,
                        FillColor = primaryColor,
                        FillTransparency = scope:Lerp(0, 1, intro),
                        Distance = scope:Lerp(5.5, 4.5, intro)
                    })
                end
            end),
            scope:Shine({
                Size = UDim2.fromScale(2.5, 2.5),
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.7),
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0.5
                    }),
                    25
                ),
                Gradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),

                [Children] = scope:New "UIAspectRatioConstraint" {}
            })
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
