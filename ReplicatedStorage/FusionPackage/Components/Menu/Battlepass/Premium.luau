local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local BattlepassProcessor = require(Package.Components.Processors.Battlepass)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ButtonBase = require(Package.Components.Base.Button),
    PointerOutline = require(Package.Components.Decals.PointerOutline),
    StarDecal = require(Package.Components.Decals.StarDecal),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    PlayerSelectionPrompt = require(Package.Components.Prompts.PlayerSelection),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ProductProcessor = require(Package.Components.Processors.Asset.Product)
}

type Properties = {
    BattlepassStates: BattlepassProcessor.State,
    [any]: any
}
local Parameters = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local battlepassStates = props.BattlepassStates
    local productStates = scope:ProductProcessor({
        Asset = battlepassStates.PremiumProduct
    })

    local unitStates = scope:UnitProcessor({
        Asset = scope:KeyOf(battlepassStates.FeaturedRewardEntries, "Premium", "Asset"),
        Data = scope:KeyOf(battlepassStates.FeaturedRewardEntries, "Premium", "Data")
    })

    -- Styling
    local _intro = scope:Intro(12)
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local shineParent = scope:Value()
    local hoverSpring = scope:Intro(25, nil, nil, buttonStates.Hovering)
    local cornerRadius = scope:Lerp(Parameters.CornerRadius, UDim.new(0, 12), buttonStates.HoverSpring)

    -- Functions
    local function promptGiftPlayerSelection(): Player?
        local thread = coroutine.running()

        scope:PlayerSelectionPrompt({
            Title = "Gift Recipient",
            OnSelect = function(player: Player)
                coroutine.resume(thread, player)
            end,
            OnCancel = function()
                coroutine.resume(thread)
            end
        })
        return coroutine.yield(thread)
    end
    local function onGift()
        local player = promptGiftPlayerSelection()
        if not player then
            return
        end

        local product = peek(productStates.Asset)
        local productId = peek(productStates.GiftProductId)
        Actions.StorePurchaseProduct(product, productId, player.UserId)
    end
    local function shine(transparency: number?)
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = transparency or 0.5,
            Gradient = battlepassStates.Gradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 10,
            CornerRadius = cornerRadius,
            Parent = shineParent
        })
    end
    shine()

    return button:set(scope:ButtonBase({
        Size = props.Size or UDim2.new(0, 320, 1, 0),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        DisableScaling = true,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = function()
            if peek(battlepassStates.Premium) then
                return
            end
            props[OnEvent("Activated")]()
        end,

        Content = scope:StyledBlock({
            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 24, 1, 24), buttonStates.Spring),
            AutomaticSize = Enum.AutomaticSize.None,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalFlex = Enum.UIFlexAlignment.SpaceBetween,

            Content = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 18),
                    PaddingBottom = UDim.new(0, 8),
                    PaddingLeft = UDim.new(0, 8),
                    PaddingRight = UDim.new(0, 8)
                },
                Header = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,

                    [Children] = {
                        scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = "Premium Pass",
                            TextSize = 36,
                            TextGradient = battlepassStates.Gradient,
                            GradientRotation = 90
                        }),
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local displayName = use(battlepassStates.Name)
                                return `{displayName} Battlepass`
                            end),
                            TextSize = 20,
                            TextTransparency = 0,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            LayoutOrder = 10
                        })
                    }
                }),
                Footer = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 16),
                    LayoutOrder = 10,

                    [Children] = {
                        Description = scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                return `Purchase the Premium Pass to unlock EXCLUSIVE Premium tier rewards!`
                            end),
                            TextSize = 16,
                            TextTransparency = 0.25,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                            [Children] = scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            }
                        }),
                        Actions = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 8),
                            Active = true,
                            LayoutOrder = 10,

                            [Children] = {
                                Buy = scope:PrimaryButton({
                                    Size = UDim2.new(1, 0, 0, 56),
                                    Text = scope:Switch(battlepassStates.Premium)({
                                        Default = "Buy Premium Pass",
                                        [true] = "Premium Unlocked!"
                                    }),
                                    TextSize = 22,
                                    Gradient = battlepassStates.Gradient,
                                    Disabled = battlepassStates.Premium,

                                    [OnEvent("Activated")] = props[OnEvent("Activated")],

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                Gift = scope:PrimaryButton({
                                    Size = UDim2.fromOffset(56, 56),
                                    Icon = Images.Icons_26px.Gift,
                                    Gradient = Colors.Gradients.Purple,
                                    LayoutOrder = 10,

                                    [OnEvent("Activated")] = onGift
                                })
                            }
                        })
                    }
                })
            },
            Styling = {
                Fill = shineParent:set(scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.Black,
                    ClipsDescendants = true,
                    ZIndex = -10,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = cornerRadius
                        },
                        scope:StarDecal({
                            Size = UDim2.fromScale(1, 1),
                            ImageTransparency = 0.75,
                            ImageGradient = scope:ScrollingGradient({
                                ColorSequence = battlepassStates.Gradient
                            }),
                            GradientTransparency = NumberSequence.new(0, 1),
                            GradientRotation = 90,
                            ImageOffset = Vector2.new(0.9, 0),

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                }
                            }
                        })
                    }
                }),
                Gradient = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = cornerRadius
                        },
                        scope:New "UIGradient" {
                            Color = battlepassStates.Gradient,
                            Transparency = NumberSequence.new(0, 0.5),
                            Rotation = 90
                        }
                    }
                },
                scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Color = Colors.White,
                    Transparency = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                    CornerRadius = cornerRadius,

                    [Children] = {
                        scope:New "UIGradient" {
                            Color = battlepassStates.Gradient,
                            Transparency = NumberSequence.new(0, 1),
                            Rotation = 90
                        }
                    }
                }),
                scope:Stroke({
                    Thickness = 2,
                    CornerRadius = cornerRadius
                }),
                scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Color = Colors.White,
                    Transparency = scope:Lerp(0.75, 0.5, buttonStates.HoverSpring),
                    CornerRadius = cornerRadius,

                    [Children] = {
                        scope:GradientShine({
                            Color = battlepassStates.Gradient,
                            Interval = 1,
                            Speed = 0.5,
                            Rotation = -90
                        })
                    }
                }),
                Shadow = scope:New "ImageLabel" {
                    Size = UDim2.fromScale(1.75, 1.75),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Image = Images.SoftGlow,
                    ImageColor3 = Colors.Black,
                    ZIndex = 10
                },
                scope:New "Frame" {
                    Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(2, 1), hoverSpring),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    ClipsDescendants = scope:Not(buttonStates.Hovering),
                    ZIndex = 15,

                    [Children] = {
                        scope:Shine({
                            Size = UDim2.fromScale(1.5, 1.5),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Gradient = battlepassStates.Gradient,

                            [Children] = {
                                scope:New "UIAspectRatioConstraint" {
                                    AspectRatio = 1.1
                                }
                            }
                        }),
                        scope:ModelDisplay({
                            Size = UDim2.fromScale(1, 1),
                            Model = unitStates.Model,
                            ModelOffset = unitStates.ViewportOffset,
                            CameraDistance = scope:Lerp(12, 11, buttonStates.Spring)
                        }),
                        scope:DirectionalSpecks({
                            Gradient = battlepassStates.Gradient,
                            Direction = -Vector2.yAxis,
                            Count = 20,
                            ClipsDescendants = true,
                            ZIndex = 50
                        })
                    }
                },

                scope:HoverStroke({
                    Hovering = buttonStates.Hovering,
                    CornerRadius = cornerRadius
                })
            }
        })
    }))
end
