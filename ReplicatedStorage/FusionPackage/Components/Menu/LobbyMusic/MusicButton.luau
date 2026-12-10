local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local BlackBlock = require(Package.Components.Base.StyledBlock.Black)
local MusicProcessor = require(Package.Components.Processors.Asset.Music)
local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    Checkered = require(Package.Components.Patterns.Checkered),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MusicProcessor = require(Package.Components.Processors.Asset.Music)
}

type Properties = BlackBlock.Properties & MusicProcessor.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ItemStates: ShopItemProcessor.State,
    OnEquip: () -> (),
    OnPurchase: () -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 108),
    AutomaticSize = Enum.AutomaticSize.None,
    StrokeTransparency = 0,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local _osClock = scope:OsClock(false)
    local musicStates = scope:MusicProcessor(props)
    local itemStates: ShopItemProcessor.State = props.ItemStates
    local hasPrice = scope:IsGreaterThan(itemStates.Price, 0)

    local hasDescription = scope:IsValid(musicStates.Description)
    local isPlaying = scope:And(musicStates.Equipped, musicStates.IsPlaying)

    -- Styling
    local gradient = musicStates.AssetGradient
    local equipSpring = scope:Spring(
        scope:Switch(musicStates.Equipped)({
            Default = 0,
            [true] = 1
        }),
        15,
        0.5
    )
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = musicStates.AssetGradient
    })

    return scope:BlackBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingLeft = scope:Lerp(UDim.new(0, 16), UDim.new(0, 8), equipSpring),
                PaddingRight = UDim.new(0, 16)
            },
            scope:Computed(function(use, scope: typeof(scope))
                local container
                if use(isPlaying) then
                    container = scope:New "CanvasGroup" {
                        Size = scope:Lerp(UDim2.fromOffset(96, 96), UDim2.fromOffset(120, 120), equipSpring),
                        BackgroundTransparency = 1
                    }
                else
                    container = scope:Frame({
                        Size = scope:Lerp(UDim2.fromOffset(96, 96), UDim2.fromOffset(120, 120), equipSpring),
                        BackgroundTransparency = 1
                    })
                end

                scope:AssetIcon({
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    -- Rotation = scope:Computed(function(use, scope: typeof(scope)) if
                    -- use(isPlaying) then local osClock = use(osClock) return osClock *
                    -- 30 end return 0 end),
                    Asset = musicStates.Asset,
                    Parent = container
                })

                return container
            end),

            scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Name = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = musicStates.Name,
                        TextSize = 24,
                        TextGradient = scope:Output(Utils.overlay, gradient),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true
                    }),
                    Info = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:BlackBlock({
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 4),
                                CornerRadius = UDim.new(1, 0),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4),
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    scope:Icon_26px({
                                        Size = UDim2.fromOffset(18, 18),
                                        Icon = Images.Icons_26px.Clock,
                                        ImageColor3 = Colors.LightGray
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local timeLength = use(musicStates.TimeLength) or 0
                                            return string.format("%02i:%02i", timeLength / 60, timeLength % 60)
                                        end),
                                        TextSize = 18,
                                        TextColor3 = Colors.LightGray,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 10
                                    })
                                }
                            })
                        }
                    }),
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasDescription) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = musicStates.Description,
                                TextSize = 18,
                                TextTransparency = 0.25,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 100
                            })
                        end
                    end)
                }
            }),
            Equip = scope:Computed(function(use, scope: typeof(scope))
                if use(musicStates.Owned) or not use(hasPrice) then
                    return scope:PrimaryButton({
                        Size = UDim2.fromOffset(200, 56),
                        Gradient = scope:Switch(musicStates.Equipped)({
                            [false] = Colors.Gradients.BrightYellow,
                            [true] = Colors.Gradients.Red
                        }),
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            if not use(musicStates.Owned) then
                                return "Locked"
                            end
                            if use(musicStates.Equipped) then
                                return "Unequip"
                            end
                            return "Equip"
                        end),
                        TextSize = 22,
                        Disabled = scope:Not(musicStates.Owned),
                        LayoutOrder = 100,

                        [OnEvent("Activated")] = props.OnEquip
                    })
                end
            end),
            Buy = scope:Computed(function(use, scope: typeof(scope))
                if not use(musicStates.Owned) and use(hasPrice) then
                    return scope:BuyButton({
                        Size = UDim2.fromOffset(200, 56),
                        TotalPrice = itemStates.Price,
                        Discount = itemStates.DiscountPercentage,
                        Currency = itemStates.Currency,
                        BuyAmount = itemStates.Amount,
                        Disabled = scope:Not(itemStates.Purchasable),
                        Text = scope:Switch(itemStates.HasInsufficientSpace)({
                            [true] = "Max Inventory"
                        }),
                        TextSize = 22,
                        Alignment = "Center",
                        LayoutOrder = 100,

                        [OnEvent("Activated")] = props.OnPurchase
                    })
                end
            end)
        },
        Styling = {
            Gradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = scope:Switch(musicStates.Equipped)({
                    [false] = 0.75,
                    [true] = 0.25
                }),
                ZIndex = -100,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new(1, 0),
                        Rotation = 90
                    }
                }
            },
            scope:ShineDecal({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = scope:Switch(musicStates.Equipped)({
                    [false] = 0.5,
                    [true] = 0
                }),
                ZIndex = -100,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new(1, 0),
                        Rotation = 90
                    }
                }
            }),
            scope:Checkered({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = 0.75,
                ZIndex = -90
            }),
            scope:Stroke({
                Thickness = 3,
                Inset = 5,
                Color = Colors.White,
                Transparency = 0.25,
                CornerRadius = props.CornerRadius,

                [Children] = scope:New "UIGradient" {
                    Color = gradient,
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            }),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(musicStates.Equipped) and not use(musicStates.IsPlaying) then
                    return scope:Stroke({
                        Color = Colors.White,
                        Thickness = 2,
                        Transparency = 0.5,
                        CornerRadius = props.CornerRadius,
                        ZIndex = -10
                    })
                end
            end),
            Playing = scope:Computed(function(use, scope: typeof(scope))
                if use(isPlaying) then
                    return {
                        scope:Stroke({
                            Color = Colors.White,
                            Thickness = 3,
                            CornerRadius = props.CornerRadius,
                            ZIndex = -10,

                            [Children] = {
                                scope:New "UIGradient" {
                                    Color = scrollingGradient
                                }
                            }
                        }),
                        scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.5,
                            ZIndex = -110,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = UDim.new(0.1, 0)
                                },
                                scope:GradientShine({
                                    Color = gradient,
                                    Speed = 0.5,
                                    Interval = 0.6,
                                    Rotation = 0
                                })
                            }
                        }
                    }
                end
            end)
        }
    }))
end
