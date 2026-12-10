local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    EquipButton = require(Package.Components.Base.AssetPreview.EquipButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    PlayerIcon = require(Package.Components.Icons.Player),
    Checkered = require(Package.Components.Patterns.Checkered),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DragonShine = require(Package.Components.Effects.DragonShine)
}

type Properties = ThemedBlock.Properties & {
    FishingStates: FishingProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Theme = "Water"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local fishingStates = props.FishingStates
    local totalCaught = scope:TKeyOf(Dependencies.PlayerData, { "Stats", "FishCaught" }, 0)

    -- Styling
    local gradient = props.Gradient
    local _intro = scope:Intro(12)

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            props.Content,

            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Icon = scope:ThemedBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Theme = "DarkWater",

                        Styling = {
                            scope:PlayerIcon({
                                Size = UDim2.fromScale(1, 1),
                                Player = Players.LocalPlayer,
                                ZIndex = 5,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = Constants.CornerRadius.Block
                                    }
                                }
                            })
                        },
                        [Children] = {
                            scope:New "UIAspectRatioConstraint" {},
                            scope:New "UIFlexItem" {
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            }
                        }
                    }),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 2),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Fishing Event",
                                TextSize = 18,
                                TextGradient = gradient,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = Players.LocalPlayer.DisplayName,
                                TextSize = 28,
                                TextGradient = Colors.Gradients.SummerWhite
                            }),
                            scope:ThemedBlock({
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Theme = "DarkWater",
                                Padding = UDim.new(0, 6),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 2),
                                        PaddingBottom = UDim.new(0, 2),
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8)
                                    },
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Fish,
                                        ImageGradient = gradient
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Computed(function(use)
                                            local totalCaught = use(totalCaught)
                                            local formattedAmount = Utils.formatNumber(totalCaught)
                                            return `{formattedAmount} Caught`
                                        end),
                                        TextSize = 18,
                                        TextGradient = gradient,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    })
                                }
                            })
                        }
                    })
                }
            }),
            Footer = scope:StyledBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                Theme = "DarkWater",
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:AssetIcon({
                        Size = UDim2.fromOffset(80, 80),
                        Asset = fishingStates.Title
                    }),
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = fishingStates.RankDisplayName,
                                TextSize = 28,
                                TextGradient = Colors.Gradients.SummerWhite,
                                GradientRotation = 90
                            }),
                            scope:LabeledBar({
                                Size = UDim2.new(1, 0, 0, 12),
                                Progress = scope:Computed(function(use)
                                    local exp = use(fishingStates.Exp)
                                    local maxExp = use(fishingStates.MaxExp)
                                    return exp / maxExp
                                end),
                                Gradient = gradient,
                                Text = scope:Computed(function(use)
                                    local exp = use(fishingStates.Exp)
                                    local maxExp = use(fishingStates.MaxExp)
                                    local formattedExp = Utils.formatNumber(exp)
                                    local formattedMaxExp = Utils.formatNumber(maxExp)
                                    return `{formattedExp}/{formattedMaxExp} Fishing EXP`
                                end),
                                TextSize = 18,
                                TextGradient = gradient,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                LayoutOrder = 20
                            })
                        }
                    })
                },
                Styling = {
                    scope:RoundFrame({
                        Size = UDim2.new(1, -4, 1, -4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.WaterShadow,
                        BackgroundTransparency = 0,
                        CornerRadius = Constants.CornerRadius.Block,
                        CornerPosition = Vector2.new(0.5, 1)
                    })
                }
            })
        }
    }))
end
