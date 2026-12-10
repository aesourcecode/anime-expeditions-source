local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

const LIFETIME = 2
const RARITY_DESCRIPTORS = {
    Default = "Nice",
    Epic = "Great",
    Legendary = "Amazing",
    Mythic = "Incredible",
    Secret = "Insane"
}

local Prompt = require(Package.Components.Base.Prompt)
local getQualityDisplayName = require(Package.Components.Fishing.getQualityDisplayName)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    UIShadow = require(Package.Components.Base.UIShadow),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    BouncingTextLabel = require(Package.Components.Base.StyledTextLabel.Bouncing),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Burst = require(Package.Components.Effects.Burst),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
}

type Properties = Prompt.Properties & {
    Data: Fusion.UsedAs<string>?
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    SinkInput = false,
    StackOrder = 100,
    UniqueID = "FishObtained"
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            -- States
            local assetStates = scope:AssetDataProcessor(props)
            local starCount = scope:Switch(assetStates.Rarity)({
                Default = 0,
                Rare = 1,
                Epic = 2,
                Legendary = 3,
                Mythic = 4,
                Secret = 5
            })

            local hasLength = scope:Computed(function(use)
                local assetData = use(assetStates.Data)
                return assetData and assetData.Length ~= nil
            end)
            local hasQuality = scope:Computed(function(use)
                local assetData = use(assetStates.Data)
                return assetData and assetData.Quality ~= nil
            end)

            -- Styling
            local intro = scope:Intro(12, 0.5)
            local smoothIntro = scope:Intro(12)
            local outro = scope:Intro(36, nil, LIFETIME)
            local alpha = scope:Lerp(intro, 0, outro)
            local smoothAlpha = scope:Lerp(smoothIntro, 0, outro)
            local gradient = assetStates.Gradient
            local scrollingGradient = scope:ScrollingGradient({
                ColorSequence = gradient,
                Keypoints = 4
            })
            local brightGradient = scope:Output(Utils.overlay, gradient, Colors.White, 1)
            local transparency = scope:Lerp(1, 0, alpha)

            table.insert(
                scope,
                task.delay(LIFETIME + 0.1, function()
                    promptScope:doCleanup()
                end)
            )

            scope:PlaySound("FishingRodSuccess")

            return scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                [Children] = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 24),

                    Styling = {
                        scope:New "UIPadding" {
                            PaddingBottom = scope:InsetPadding(
                                "Bottom",
                                scope:Lerp(UDim.new(0, 120), UDim.new(0, 240), smoothAlpha),
                                false
                            )
                        },
                        scope:ThemedBlock({
                            Size = scope:Lerp(UDim2.fromOffset(320, 64), UDim2.fromOffset(560, 128), smoothAlpha),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Position = UDim2.fromScale(0.5, 1),
                            AnchorPoint = Vector2.new(0.5, 1),
                            Rotation = scope:Lerp(-30, 0, smoothIntro),
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 24),
                            Theme = "Outlined",
                            BackgroundTransparency = scope:Lerp(1, 0.1, alpha),
                            StrokeTransparency = transparency,
                            Gradient = scrollingGradient,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12),
                                    PaddingLeft = UDim.new(0, 24),
                                    PaddingRight = UDim.new(0, 24)
                                },
                                scope:AssetIcon({
                                    Size = scope:Lerp(UDim2.fromOffset(40, 40), UDim2.fromOffset(160, 160), alpha),
                                    AssetStates = assetStates,
                                    ImageTransparency = transparency,

                                    [Children] = {
                                        scope:Shine({
                                            Size = UDim2.fromScale(2, 2),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Gradient = gradient,
                                            Transparency = transparency,
                                            ZIndex = -1000
                                        }),
                                        scope:Burst({
                                            Size = UDim2.fromScale(4, 4),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            Gradient = brightGradient,
                                            Count = 16,
                                            Lifetime = 2,
                                            ZIndex = 10
                                        }),
                                        scope:SparkleRing({
                                            Size = UDim2.fromScale(1.25, 1.25),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Gradient = brightGradient,
                                            GradientRotation = 45,
                                            ImageTransparency = 0.25,
                                            ZIndex = 100
                                        })
                                    }
                                }),
                                scope:Block({
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    LayoutOrder = 10,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill,
                                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                        },
                                        scope:BouncingTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Computed(function(use)
                                                local rarity = use(assetStates.Rarity)
                                                local descriptor = RARITY_DESCRIPTORS[rarity]
                                                    or RARITY_DESCRIPTORS.Default
                                                return `{descriptor} Catch!`
                                            end),
                                            TextSize = 18,
                                            TextGradient = brightGradient,
                                            TextTransparency = transparency,
                                            StrokeTransparency = transparency,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                            BounceHeight = 8
                                        }),
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Computed(function(use)
                                                local assetData = use(assetStates.Data) or {}
                                                local displayName = assetData.CatchDisplayName
                                                    or use(assetStates.DisplayName)
                                                local hasQuality = use(hasQuality)
                                                if hasQuality then
                                                    local assetData = use(assetStates.Data)
                                                    local quality = assetData.Quality or 0
                                                    local qualityName = getQualityDisplayName(quality)
                                                    displayName = `{qualityName} {displayName}`
                                                end
                                                return displayName
                                            end),
                                            TextSize = 28,
                                            TextGradient = Colors.Gradients.White,
                                            TextTransparency = transparency,
                                            StrokeTransparency = transparency,
                                            GradientRotation = 90,
                                            LayoutOrder = 10
                                        }),
                                        Padding = scope:New "Frame" {
                                            Size = UDim2.fromOffset(0, 8),
                                            BackgroundTransparency = 1,
                                            LayoutOrder = 15
                                        },
                                        scope:Block({
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            Padding = UDim.new(0, 8),
                                            LayoutOrder = 20,

                                            [Children] = {
                                                Rarity = scope:ThemedBlock({
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                                    Theme = "Outlined",
                                                    Gradient = scrollingGradient,
                                                    BackgroundTransparency = transparency,
                                                    StrokeTransparency = transparency,
                                                    Padding = UDim.new(0, -6),

                                                    Content = {
                                                        scope:New "UIPadding" {
                                                            PaddingTop = UDim.new(0, 2),
                                                            PaddingBottom = UDim.new(0, 2),
                                                            PaddingLeft = UDim.new(0, 8),
                                                            PaddingRight = UDim.new(0, 8)
                                                        },
                                                        scope:ForPairs(
                                                            scope:Output(table.create, starCount, true),
                                                            function(use, scope: typeof(scope), index: number)
                                                                return index,
                                                                    scope:Icon_26px({
                                                                        Icon = Images.Icons_26px.AscensionStar,
                                                                        ImageGradient = Colors.Gradients.Yen,
                                                                        ImageTransparency = transparency
                                                                    })
                                                            end
                                                        )
                                                    }
                                                }),
                                                Length = scope:ThemedBlock({
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                                    Theme = "Outlined",
                                                    Gradient = scrollingGradient,
                                                    BackgroundTransparency = transparency,
                                                    StrokeTransparency = transparency,
                                                    Padding = UDim.new(0, 6),
                                                    Visible = hasLength,
                                                    LayoutOrder = 10,

                                                    Content = {
                                                        scope:New "UIPadding" {
                                                            PaddingTop = UDim.new(0, 2),
                                                            PaddingBottom = UDim.new(0, 2),
                                                            PaddingLeft = UDim.new(0, 8),
                                                            PaddingRight = UDim.new(0, 8)
                                                        },
                                                        scope:Icon_26px({
                                                            Icon = Images.Icons_26px.Length,
                                                            ImageGradient = Colors.Gradients.White,
                                                            ImageTransparency = transparency
                                                        }),
                                                        scope:StyledTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = scope:Computed(function(use)
                                                                local assetData = use(assetStates.Data)
                                                                local assetInfo = use(assetStates.Info)
                                                                local length = assetData.Length or 0
                                                                local lengthRange = assetInfo.Length
                                                                    or { math.random(5, 10), math.random(10, 15) }
                                                                local displayLength = lengthRange[1]
                                                                    + (lengthRange[2] - lengthRange[1]) * length
                                                                local roundedLength =
                                                                    Utils.roundNumber(displayLength, 1)
                                                                return `{roundedLength} in.`
                                                            end),
                                                            TextSize = 18,
                                                            TextGradient = Colors.Gradients.White,
                                                            TextTransparency = transparency,
                                                            StrokeTransparency = transparency,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.ExtraBold
                                                            )
                                                        })
                                                    }
                                                })
                                            }
                                        })
                                    }
                                })
                            },
                            Styling = {
                                scope:ShineDecal({
                                    Size = UDim2.fromScale(1, 1),
                                    ImageGradient = scrollingGradient,
                                    ImageTransparency = scope:Lerp(1, 0.25, alpha),
                                    GradientTransparency = NumberSequence.new(0, 1),
                                    GradientRotation = 90,
                                    ZIndex = 5
                                })
                            },
                            Overlay = {
                                scope:ShineSwipe({
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 0.5,
                                    Gradient = brightGradient,
                                    Lifetime = 1,
                                    Rotation = -90,
                                    CornerRadius = Constants.CornerRadius.Block,
                                    ZIndex = 100
                                })
                            }
                        })
                    },
                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill,
                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                        },
                        scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        }
                    }
                })
            })
        end
    }))
    return promptScope
end
