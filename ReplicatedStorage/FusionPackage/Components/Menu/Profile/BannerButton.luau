local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    WheelDesign = require(Package.Components.Decals.WheelDesign),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner)
}

type Properties = ButtonBase.Properties & {
    Banner: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    OnEquip: () -> (),
    OnPreview: (image: string) -> (),
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 120),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local previewBanner = scope:GetState("ProfileBannerPreview")
    local bannerStates = scope:ProfileBannerProcessor({
        Asset = props.Banner
    })
    local isPreviewing = scope:IsEqual(previewBanner, bannerStates.Image)

    -- Styling
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = bannerStates.AssetGradient
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 24),
                PaddingRight = UDim.new(0, 24)
            },
            scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = bannerStates.DisplayName,
                        TextSize = 26,
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = bannerStates.AssetGradient,
                            Disabled = scope:Not(bannerStates.Equipped)
                        }),
                        GradientRotation = 0,
                        TextXAlignment = Enum.TextXAlignment.Left
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = bannerStates.Description,
                        TextSize = 20,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextWrapped = true,
                        LayoutOrder = 10
                    })
                }
            }),
            Preview = scope:PrimaryButton({
                Size = UDim2.fromOffset(56, 56),
                Icon = Images.Icons_26px.Eye,
                Gradient = scope:Switch(isPreviewing)({
                    [false] = Colors.Gradients.Grey,
                    [true] = props.Gradient
                }),

                [Keys.Tooltip] = "Preview",
                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                [OnEvent("Activated")] = function()
                    props.OnPreview(peek(bannerStates.Asset))
                end
            }),
            Equip = scope:PrimaryButton({
                Size = UDim2.fromOffset(180, 56),
                Gradient = Colors.Gradients.Green,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if not use(bannerStates.Owned) then
                        return "Locked"
                    end
                    if use(bannerStates.Equipped) then
                        return "Equipped"
                    end
                    return "Equip"
                end),
                TextSize = 22,
                Disabled = scope:Or(scope:Not(bannerStates.Owned), bannerStates.Equipped),
                LayoutOrder = 10,

                [OnEvent("Activated")] = props.OnEquip
            })
        },
        Styling = {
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
            Preview = scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = bannerStates.Image,
                ImageTransparency = 0.25,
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
                Transparency = 0.9,
                CornerRadius = props.CornerRadius,
                ZIndex = 10
            }),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(bannerStates.Equipped) then
                    return scope:Stroke({
                        Color = Colors.White,
                        Thickness = 2,
                        CornerRadius = props.CornerRadius,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = scrollingGradient
                            }
                        }
                    })
                end
            end)
        }
    }))
end
