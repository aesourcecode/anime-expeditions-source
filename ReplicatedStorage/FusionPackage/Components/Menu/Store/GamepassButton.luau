local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local RenderContext = require(Package.Utils.RenderContext)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ButtonBase = require(Package.Components.Base.Button)
local ProductProcessor = require(Package.Components.Processors.Asset.Product)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ButtonBase = require(Package.Components.Base.Button),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ProductIcon = require(Package.Components.Icons.Product),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Checkered = require(Package.Components.Patterns.Checkered),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Shine = require(Package.Components.Effects.Shine),
    ProductProcessor = require(Package.Components.Processors.Asset.Product)
}

type Properties = ButtonBase.Properties & {
    ProductStates: ProductProcessor.State?,
    ProductId: Fusion.UsedAs<number>,
    Tag: Fusion.UsedAs<string>?,
    Shining: Fusion.UsedAs<boolean>?,
    ContentScale: Fusion.UsedAs<number>?,
    OnGift: ((product: string, productId: number) -> ())?,
    OnPreview: (product: string, productId: number) -> (),
    OnPurchase: (product: string, productId: number) -> ()
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 330),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    CornerRadius = UDim.new(0, 8),
    DisableScaling = true,
    OnPurchase = Actions.StorePurchaseProduct
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local renderContext = RenderContext.get(scope)
    local productStates = props.ProductStates or scope:ProductProcessor(props)

    -- States

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, 25)
    local contentScale = props.ContentScale or 1
    local tag = scope:Fallback(props.Tag, productStates.Tag)
    local hasTag = scope:IsValid(tag)

    -- Functions
    local function onPurchase()
        if renderContext and not peek(renderContext.Active) then
            return
        end
        props.OnPurchase(peek(productStates.Asset), peek(productStates.ProductId))
    end
    local function onGift()
        if renderContext and not peek(renderContext.Active) then
            return
        end
        props.OnGift(peek(productStates.Asset), peek(productStates.GiftProductId))
    end

    return button:set(scope:ButtonBase(Utils.merge(props, {
        [OnEvent("Activated")] = onPurchase,

        Content = {

            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),

                Content = {
                    props.Content,

                    scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 12),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            Icon = scope:New "Frame" {
                                Size = UDim2.fromOffset(120, 120),
                                BackgroundTransparency = 1,

                                [Children] = {
                                    scope:ProductIcon({
                                        Size = UDim2.fromScale(1, 1),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Asset = productStates.Asset,
                                        IconShine = buttonStates.Hovering
                                    }),
                                    scope:Shine({
                                        Size = scope:Lerp(
                                            UDim2.fromScale(2, 2),
                                            UDim2.fromScale(2.5, 2.5),
                                            buttonStates.Spring
                                        ),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Gradient = scope:Output(Utils.overlay, productStates.AssetGradient),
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
                                    })
                                }
                            },
                            Content = scope:Block({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 10,
                                ZIndex = 5,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    Text = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, -2),

                                        [Children] = {
                                            Name = scope:GlowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = productStates.Name,
                                                TextGradient = productStates.AssetGradient,
                                                GradientRotation = 90,
                                                TextSize = 32
                                            }),
                                            Description = scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = productStates.Description,
                                                TextSize = 18,
                                                TextTransparency = 0.25,
                                                TextWrapped = true,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 10
                                            })
                                        }
                                    }),
                                    Information = scope:Computed(function(use, scope: typeof(scope))
                                        if use(productStates.HasInformation) then
                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = props.HorizontalAlignment,
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:ForPairs(
                                                        scope:Fallback(productStates.Information, {}),
                                                        function(use, scope: typeof(scope), index: number, text: string)
                                                            return index,
                                                                scope:StyledTextLabel({
                                                                    Size = UDim2.fromScale(1, 0),
                                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                                    Text = `• {text}`,
                                                                    TextSize = 20,
                                                                    TextWrapped = true,
                                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                                    FontFace = Font.fromName(
                                                                        "Montserrat",
                                                                        Enum.FontWeight.Bold
                                                                    ),
                                                                    LayoutOrder = index
                                                                })
                                                        end
                                                    )
                                                }
                                            })
                                        end
                                    end)
                                }
                            })
                        },
                        Styling = {
                            scope:RoundFrame({
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = 0.25,
                                CornerRadius = props.CornerRadius,
                                CornerPosition = Vector2.new(0.5, 0),
                                ZIndex = 10,

                                [Children] = {
                                    Gradient = scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundTransparency = 0.25,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = props.CornerRadius
                                            },
                                            scope:New "UIGradient" {
                                                Color = productStates.AssetGradient,
                                                Transparency = NumberSequence.new(1, 0),
                                                Rotation = 90
                                            }
                                        }
                                    },
                                    scope:Checkered({
                                        Size = UDim2.fromScale(1, 1),
                                        ImageColor3 = Colors.Black,
                                        ImageTransparency = 0.9,
                                        ZIndex = 10,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = props.CornerRadius
                                            }
                                        }
                                    })
                                }
                            }),
                            LeftShine = scope:New "Frame" {
                                Size = UDim2.new(0.5, 0, 0, 160),
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.new(0, 1),
                                BackgroundTransparency = scope:Lerp(0.75, 0.5, buttonStates.Spring),
                                ZIndex = 25,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Color = productStates.AssetGradient,
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.5, 1),
                                            NumberSequenceKeypoint.new(0.501, 0.8),
                                            NumberSequenceKeypoint.new(1, 1)
                                        }),
                                        Rotation = 110
                                    }
                                }
                            },
                            RightShine = scope:New "Frame" {
                                Size = UDim2.new(0.5, 0, 0, 160),
                                Position = UDim2.fromScale(1, 1),
                                AnchorPoint = Vector2.new(1, 1),
                                BackgroundTransparency = scope:Lerp(0.75, 0.5, buttonStates.Spring),
                                ZIndex = 25,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Color = productStates.AssetGradient,
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.5, 1),
                                            NumberSequenceKeypoint.new(0.501, 0.8),
                                            NumberSequenceKeypoint.new(1, 1)
                                        }),
                                        Rotation = 70
                                    }
                                }
                            },
                            Hover = scope:Computed(function(use, scope: typeof(scope))
                                if use(buttonStates.Hovering) then
                                    return scope:RoundFrame({
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = scope:Lerp(1, 0.5, buttonStates.Spring),
                                        CornerRadius = props.CornerRadius,
                                        CornerPosition = Vector2.new(0.5, 0),
                                        ZIndex = 30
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
                    Footer = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            Gift = scope:Computed(function(use, scope: typeof(scope))
                                if props.OnGift then
                                    return scope:PrimaryButton({
                                        Size = UDim2.fromOffset(56, 56),
                                        Icon = Images.Icons_26px.Gift,
                                        Gradient = Colors.Gradients.Purple,
                                        LayoutOrder = 90,

                                        [Keys.Tooltip] = "Gift Player",
                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                        [OnEvent("Activated")] = onGift
                                    })
                                end
                            end),
                            scope:BuyButton({
                                Size = UDim2.fromOffset(240, 56),
                                Price = productStates.Price,
                                Currency = "Robux",
                                TextSize = 22,
                                Disabled = scope:Not(productStates.IsPurchasable),
                                LayoutOrder = 100,

                                [OnEvent("Activated")] = onPurchase
                            })
                        },
                        Styling = scope:RoundFrame({
                            BackgroundColor3 = Colors.DarkerGray,
                            CornerRadius = props.CornerRadius,
                            CornerPosition = Vector2.new(0.5, 1)
                        })
                    })
                },
                Styling = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            }
                        }
                    },
                    Glow = scope:BorderGlow({
                        Size = UDim2.new(1, 64, 1, 64),
                        ImageTransparency = 0.75,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Color = productStates.AssetGradient,
                            Rotation = 90
                        }
                    })
                },
                Overlay = {
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = UDim2.new(1, -12, 0, 12),
                        AnchorPoint = Vector2.xAxis,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 8),
                        ZIndex = 100,

                        [Children] = {
                            PurchaseLimit = scope:Computed(function(use, scope: typeof(scope))
                                if not use(productStates.IsPurchasable) then
                                    return scope:DarkTag({
                                        Position = UDim2.new(1, 8, 0, 0),
                                        AnchorPoint = Vector2.new(1, 0.5),
                                        Text = "Already Owned",
                                        TextTransparency = 0.25,
                                        Gradient = productStates.AssetGradient,
                                        VerticalPadding = UDim.new(0, 4),
                                        ZIndex = 100
                                    })
                                end
                            end)
                        }
                    }),
                    Tag = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasTag) then
                            return scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Position = UDim2.new(0, 16, 0, 0),
                                AnchorPoint = Vector2.new(0, 0.5),
                                Text = tag,
                                TextGradient = scope:ScrollingGradient({
                                    ColorSequence = scope:Output(
                                        Utils.overlay,
                                        productStates.AssetGradient,
                                        Colors.White,
                                        0.5
                                    )
                                }),
                                GradientRotation = 0,
                                TextSize = 22,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                ZIndex = 100
                            })
                        end
                    end),
                    Shine = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Shining) then
                            return {
                                GradientShine = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 0.75,
                                    ZIndex = 10,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = props.CornerRadius
                                        },
                                        scope:GradientShine({
                                            Color = productStates.AssetGradient,
                                            Speed = 0.5,
                                            Interval = 2,
                                            Rotation = 45
                                        })
                                    }
                                },
                                ShineStroke = scope:Stroke({
                                    Thickness = 2,
                                    Inset = 2,
                                    Color = Colors.White,
                                    Transparency = 0.25,
                                    CornerRadius = props.CornerRadius,

                                    [Children] = scope:GradientShine({
                                        Color = productStates.AssetGradient,
                                        Speed = 0.5,
                                        Interval = 2,
                                        Rotation = 45
                                    })
                                })
                            }
                        end
                    end),
                    InnerStroke = scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.White,
                        Transparency = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = productStates.AssetGradient,
                            Rotation = -90
                        }
                    }),
                    InnerStroke2 = scope:Stroke({
                        Thickness = 4,
                        Inset = 6,
                        Color = Colors.White,
                        Transparency = scope:Lerp(0.95, 0.9, buttonStates.HoverSpring),
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = scope:Output(Utils.overlay, productStates.AssetGradient),
                            Rotation = -90
                        }
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Inset = 0,
                        Color = Colors.Black,
                        Transparency = 0,
                        CornerRadius = props.CornerRadius
                    }),
                    scope:HoverStroke({
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    })
                }
            })
        }
    })))
end
