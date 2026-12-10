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
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    Sizeless = require(Package.Components.Base.Sizeless),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ElementIcon = require(Package.Components.Icons.Element),
    WindDecal = require(Package.Components.Decals.Wind),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ElementProcessor = require(Package.Components.Processors.Element),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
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

    local elementStates = scope:ElementProcessor({
        Element = scope:TKeyOf(eventStates.Info, { "Element" }, "Neutral")
    })
    local randomUnitA = scope:Computed(function(use, scope: typeof(scope))
        local assets = Dependencies.Information.Units
        local element = use(elementStates.Element)

        for assetName, assetInfo in assets do
            if assetInfo.Hidden or assetInfo.Element ~= element then
                continue
            end

            return assetName
        end
    end)
    local randomUnitB = scope:Computed(function(use, scope: typeof(scope))
        local assets = Dependencies.Information.Units
        local element = use(elementStates.Element)
        local randomUnitA = use(randomUnitA)

        for assetName, assetInfo in assets do
            if assetInfo.Hidden or assetInfo.Element ~= element then
                continue
            end

            if not string.find(randomUnitA, assetName) and not string.find(assetName, randomUnitA) then
                return assetName
            end
        end
    end)
    local unitAStates = scope:UnitProcessor({
        Asset = randomUnitA
    })
    local unitBStates = scope:UnitProcessor({
        Asset = randomUnitB
    })

    -- Styling
    local intro = scope:Intro(6)
    local primaryColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value")

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 48),
                PaddingBottom = UDim.new(0, 48),
                PaddingLeft = UDim.new(0, 48),
                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
            },
            Header = scope:Block({
                Size = UDim2.fromOffset(800, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 80), UDim.new(), intro)
                    },
                    scope:Block({
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = scope:Lerp(UDim.new(0, 64), UDim.new(), intro),

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = scope:Lerp(1.25, 1, intro)
                            },
                            scope:WindDecal({
                                Size = UDim2.fromOffset(169 * 1.5, 64 * 1.5),
                                MirrorXAxis = true,

                                [Children] = scope:New "UIGradient" {
                                    Color = eventStates.Gradient
                                }
                            }),
                            scope:ElementIcon({
                                Size = UDim2.fromOffset(112, 112),
                                Element = elementStates.Element,

                                [Children] = scope:New "UIScale" {
                                    Scale = scope:Lerp(1.25, 1, intro)
                                }
                            }),
                            scope:WindDecal({
                                Size = UDim2.fromOffset(169 * 1.5, 64 * 1.5),

                                [Children] = scope:New "UIGradient" {
                                    Color = eventStates.Gradient,
                                    Rotation = 180
                                }
                            })
                        }
                    }),
                    scope:Block({
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, -18),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:ShadowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = elementStates.Name,
                                TextSize = 72,
                                TextGradient = eventStates.Gradient,
                                GradientRotation = 90,
                                StrokeThickness = 5,
                                ShadowOffset = Vector2.new(0, 4)
                            }),
                            scope:ShadowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Weather",
                                TextSize = 72,
                                TextGradient = eventStates.Gradient,
                                GradientRotation = 90,
                                StrokeThickness = 5,
                                ShadowOffset = Vector2.new(0, 4),
                                LayoutOrder = 10
                            })
                        }
                    }),
                    Timer = scope:EventTimer({
                        EventStates = eventStates,
                        LayoutOrder = 20
                    }),
                    Padding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 24),
                        LayoutOrder = 25
                    }
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 50,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UISizeConstraint" {
                        MaxSize = Vector2.new(1080, math.huge)
                    },
                    props.Content
                }
            }),
            SubFooter = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasSubFooter) then
                    return scope:Block({
                        Size = UDim2.fromOffset(640, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 90,

                        [Children] = {
                            ProgressDisplay = scope:Computed(function(use, scope: typeof(scope))
                                if use(eventStates.ProgressDisplay) == "Progress" then
                                    return scope:ProgressDisplay(Utils.merge(props, {
                                        Size = UDim2.fromOffset(640, 20),
                                        LayoutOrder = 100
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
                    })
                end
            end),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(eventStates.HasFooter) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        LayoutOrder = 100,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingBottom = scope:Lerp(UDim.new(0, 64), UDim.new(), intro)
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
            FeaturedUnitA = scope:ViewportModel({
                Size = UDim2.fromOffset(640, 640),
                Position = UDim2.fromScale(0.15, 0.6),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Model = unitAStates.Model,
                Offset = scope:Computed(function(use, scope: typeof(scope))
                    local intro = use(intro)
                    local yPos = (1 - intro) * -1
                    return CFrame.new(0, yPos, 0) * CFrame.fromOrientation(0, 0.5, 0)
                end),
                OutlineColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value"),
                OutlineTransparency = 0.5,
                FillColor = scope:Lerp(primaryColor, Colors.Black, intro),
                FillTransparency = scope:Lerp(0, 0.2, intro),
                LightColor = primaryColor,
                Distance = scope:Lerp(7.5, 5.5, intro),
                DisableEffects = true
            }),
            FeaturedUnitB = scope:ViewportModel({
                Size = UDim2.fromOffset(640, 640),
                Position = UDim2.fromScale(0.85, 0.6),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Model = unitBStates.Model,
                Offset = scope:Computed(function(use, scope: typeof(scope))
                    local intro = use(intro)
                    local yPos = (1 - intro) * -1
                    return CFrame.new(0, yPos, 0) * CFrame.fromOrientation(0, -0.5, 0)
                end),
                OutlineColor = scope:KeyOf(eventStates.Gradient, "Keypoints", 2, "Value"),
                OutlineTransparency = 0.5,
                FillColor = scope:Lerp(primaryColor, Colors.Black, intro),
                FillTransparency = scope:Lerp(0, 0.2, intro),
                LightColor = primaryColor,
                Distance = scope:Lerp(7.5, 5.5, intro),
                DisableEffects = true
            }),
            scope:DirectionalSpecks({
                Gradient = scope:Output(Utils.overlay, eventStates.ActiveGradient),
                Direction = Vector2.xAxis,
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
        Overlay = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = intro
        },
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
