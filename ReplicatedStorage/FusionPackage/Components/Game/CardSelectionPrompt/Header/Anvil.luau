local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonStates = require(Package.State.ButtonStates)
local GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Image = require(Package.Components.Base.Image),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AnvilDecal = require(Package.Components.Decals.AnvilDecal),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Shine = require(Package.Components.Effects.Shine),
    SetLabel = require(Package.Components.Gamemodes.Expedition.Set.SetLabel)
}

type Properties = StyledBlock.Properties & {
    UpgradeStates: GameUpgradeProcessor.State,
    ButtonStates: ButtonStates.State,
    Confirmed: Fusion.UsedAs<boolean>?,
    Intro: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    ZIndex = 10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local upgradeStates: GameUpgradeProcessor.State = props.UpgradeStates
    local buttonStates: ButtonStates.State = props.ButtonStates

    -- Styling
    local intro = props.Intro or scope:Intro(12)
    local gradient = scope:Switch(upgradeStates.Rarity)({
        Default = Colors.Gradients.White,
        Epic = Colors.Gradients.Third,
        Legendary = Colors.Gradients.Second,
        Mythic = Colors.Gradients.First,
        Rainbow = Colors.Gradients.Rainbow
    })

    local brightGradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)
    local _hasStars = scope:IsGreaterThan(upgradeStates.Stars, 0)

    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 5
    })
    local brightScrollingGradient = scope:ScrollingGradient({
        ColorSequence = brightGradient,
        Keypoints = 5
    })

    return scope:StyledBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, -12),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 48),
                PaddingBottom = UDim.new(0, 48)
            },
            Icon = scope:StyledBlock({
                ZIndex = -10,

                Content = {
                    scope:Image({
                        Size = scope:Lerp(
                            UDim2.fromOffset(320, 320),
                            scope:Lerp(
                                UDim2.fromOffset(112, 112),
                                UDim2.fromOffset(128, 128),
                                buttonStates.HoverSelectionSpring
                            ),
                            intro
                        ),
                        Image = upgradeStates.Icon,
                        ImageGradient = scope:Switch(buttonStates.Selected)({
                            [false] = scrollingGradient,
                            [true] = brightScrollingGradient
                        }),
                        GradientRotation = 45
                    })
                },
                Styling = {
                    scope:SoftGlow({
                        Size = UDim2.fromScale(2, 2),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        ImageColor3 = Colors.White,
                        ImageTransparency = 0.5,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Color = scrollingGradient,
                            Rotation = 45
                        }
                    })
                }
            }),
            Text = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 2),
                LayoutOrder = 10,

                [Children] = {
                    Name = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = upgradeStates.Name,
                        TextSize = 28,
                        TextGradient = scrollingGradient,
                        GradientRotation = 0,
                        TextXAlignment = Enum.TextXAlignment.Center
                    }),
                    Rarity = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Output(string.format, "%s Upgrade", upgradeStates.Rarity),
                        TextSize = 18,
                        TextGradient = brightScrollingGradient,
                        GradientRotation = 0,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 20
                    })
                }
            })
        },
        Styling = {
            scope:AnvilDecal({
                Size = scope:Lerp(
                    UDim2.fromScale(1.25, 1.25),
                    UDim2.fromScale(1.5, 1.5),
                    buttonStates.HoverSelectionSpring
                ),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = scope:Lerp(0, 15, buttonStates.HoverSelectionSpring),
                ImageTransparency = scope:Lerp(0.5, 0, buttonStates.HoverSelectionSpring),
                ImageColor3 = Colors.Black,
                Style = "Filled",

                [Children] = {
                    scope:New "UIGradient" {
                        Color = brightScrollingGradient,
                        Rotation = 90
                    },
                    scope:AnvilDecal({
                        Size = UDim2.fromScale(1, 1),
                        ImageTransparency = 0.1,
                        Style = "Outlined",

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = brightScrollingGradient,
                                Transparency = NumberSequence.new(0, 1),
                                Rotation = 90
                            }
                        }
                    }),
                    scope:SparkleDecal({
                        Position = UDim2.fromScale(0.25, 0.5),
                        Rotation = scope:Lerp(0, -15, buttonStates.HoverSelectionSpring),
                        AnchorPoint = scope:Lerp(
                            Vector2.new(0.5, 0.5),
                            Vector2.new(1, 1),
                            buttonStates.HoverSelectionSpring
                        ),
                        ImageTransparency = scope:Lerp(1, 0, buttonStates.HoverSelectionSpring),
                        ImageColor3 = Colors.Black,
                        MirrorYAxis = true,

                        DirectChildren = scope:SparkleDecal({
                            Position = UDim2.fromOffset(4, -4),
                            AnchorPoint = Vector2.zero,
                            ImageTransparency = scope:Lerp(1, 0, buttonStates.HoverSelectionSpring),
                            MirrorYAxis = true,

                            [Children] = scope:New "UIGradient" {
                                Color = scrollingGradient,
                                Rotation = 45
                            }
                        })
                    }),
                    scope:SparkleDecal({
                        Position = UDim2.fromScale(0.75, 0.5),
                        Rotation = scope:Lerp(0, -15, buttonStates.HoverSelectionSpring),
                        AnchorPoint = scope:Lerp(
                            Vector2.new(0.5, 0.5),
                            Vector2.new(0, 0),
                            buttonStates.HoverSelectionSpring
                        ),
                        ImageTransparency = scope:Lerp(1, 0, buttonStates.HoverSelectionSpring),
                        ImageColor3 = Colors.Black,
                        MirrorXAxis = true,
                        MirrorYAxis = true,

                        DirectChildren = scope:SparkleDecal({
                            Position = UDim2.fromOffset(4, 4),
                            AnchorPoint = Vector2.zero,
                            ImageTransparency = scope:Lerp(1, 0, buttonStates.HoverSelectionSpring),
                            MirrorXAxis = true,
                            MirrorYAxis = true,

                            [Children] = scope:New "UIGradient" {
                                Color = scrollingGradient,
                                Rotation = 45
                            }
                        })
                    })
                }
            }),
            scope:Shine({
                Size = UDim2.fromScale(2, 2),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Gradient = scrollingGradient,
                GradientRotation = 45,
                Transparency = scope:Lerp(1, 0.25, buttonStates.HoverSelectionSpring),
                ZIndex = -10,

                [Children] = scope:New "UIAspectRatioConstraint" {}
            })
        }
    }))
end
