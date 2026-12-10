local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StarDecal = require(Package.Components.Decals.StarDecal),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleBackground = require(Package.Components.Effects.SparkleBackground),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Checkered = require(Package.Components.Patterns.Checkered)
}

export type Properties = StyledBlock.Properties & {
    SubHeaderText: Fusion.UsedAs<string>?,
    HeaderText: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HidePreview: Fusion.UsedAs<boolean>?,
    HeaderContent: Fusion.Child?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States

    -- Styling
    local _intro = scope:Intro(8)
    local component = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)

    local hasSubHeaderText = scope:IsValid(props.SubHeaderText)
    local hasHeaderText = scope:IsValid(props.HeaderText)
    local hasHeader = scope:Or(hasSubHeaderText, hasHeaderText)

    local gradient = scope:Fallback(props.Gradient, Colors.Gradients.Rare)
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 3,
        StepTime = 1 / 25
    })

    return component:set(scope:StyledBlock(Utils.merge(props, {
        FillDirection = Enum.FillDirection.Vertical,

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Headers = scope:Computed(function(use, scope: typeof(scope))
                if use(hasHeader) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 4),

                        [Children] = {
                            props.HeaderContent,

                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 4)
                            },
                            Text = scope:Block({
                                AutomaticSize = Enum.AutomaticSize.Y,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    SubHeader = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasSubHeaderText) then
                                            return scope:FlowLabel({
                                                Size = UDim2.fromScale(1.5, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = props.SubHeaderText,
                                                TextSize = 20,
                                                TextGradient = scrollingGradient,
                                                GradientRotation = 0,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            })
                                        end
                                    end),
                                    Header = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasHeaderText) then
                                            return scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = props.HeaderText,
                                                TextSize = 28,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                TextWrapped = true,
                                                LayoutOrder = 10
                                            })
                                        end
                                    end)
                                }
                            })
                        }
                    })
                end
            end)
        },
        Styling = {
            props.Styling,

            scope:DirectionalSpecks({
                Gradient = gradient,
                Direction = -Vector2.yAxis,
                Count = 16,
                ClipsDescendants = true,
                ZIndex = 100
            }),

            PreviewEffects = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HidePreview) then
                    return
                end

                return {
                    scope:Shine({
                        Size = UDim2.fromScale(1.75, 1.75),
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local inputPosition = use(inputPosition) or Vector2.zero
                            return UDim2.fromScale(0.5 + inputPosition.X * 0.05, 0.5 + inputPosition.Y * 0.05)
                        end),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = scope:ScrollingGradient({
                            ColorSequence = scope:Output(Utils.overlay, gradient),
                            Keypoints = 3
                        }),
                        Transparency = 0,
                        GradientRotation = 90,
                        StaticGradient = true,
                        TransparencyGradient = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(0.8, 1),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        ZIndex = -50,

                        [Children] = {
                            scope:New "UIAspectRatioConstraint" {}
                        }
                    }),
                    Shadow = scope:New "ImageLabel" {
                        Size = UDim2.fromScale(2, 2),
                        Position = UDim2.fromScale(0.5, 0.55),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = Images.SoftGlow,
                        ImageColor3 = Colors.Black,
                        ZIndex = -40
                    }
                }
            end),
            Background = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                ClipsDescendants = true,
                ZIndex = -90,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:StarDecal({
                        Size = UDim2.fromScale(1.2, 1.2),
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local inputPosition = use(inputPosition) or Vector2.zero
                            return UDim2.fromScale(0.5 + inputPosition.X * 0.2, 0.5 + inputPosition.Y * 0.2)
                        end),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageTransparency = 0.75,
                        ZIndex = 20,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = scrollingGradient,
                                Transparency = NumberSequence.new(0, 1),
                                Rotation = 90
                            }
                        }
                    })
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.White,
                Transparency = 0.5,
                CornerRadius = UDim.new(0, 8),
                ZIndex = -40,

                [Children] = scope:New "UIGradient" {
                    Color = scrollingGradient,
                    Rotation = 45
                }
            }),
            scope:Stroke({
                Thickness = 4,
                CornerRadius = UDim.new(0, 8),
                ZIndex = -40
            }),
            Gradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.White,
                ZIndex = -80,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = scrollingGradient,
                        Transparency = NumberSequence.new(0.75, 0),
                        Rotation = 90
                    }
                }
            },
            scope:Checkered({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = 0.75,
                ZIndex = -70,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }),
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.5,
                BackgroundColor3 = Colors.Black,
                ZIndex = -60,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 0),
                            NumberSequenceKeypoint.new(0.4, 0),
                            NumberSequenceKeypoint.new(1, 1)
                        }),
                        Rotation = 90
                    }
                }
            }
        },
        [Children] = props[Children]
    })))
end
