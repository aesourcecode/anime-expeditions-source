local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    ProductIcon = require(Package.Components.Icons.Product),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    ButtonBase = require(Package.Components.Base.Button),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingStars = require(Package.Components.Effects.ScrollingStars),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    PriceTag = require(script.PriceTag),
    LuckOddsButton = require("@game/ReplicatedStorage/FusionPackage/Components/Prompts/LuckOddsButton")
}

type Properties = {
    Asset: Fusion.UsedAs<string>?,
    [any]: any
}

local CORNER_RADIUS = UDim.new(0, 8)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local shineParent = scope:Value()

    local productStates = scope:ProductProcessor(props)
    local hasDescription = scope:IsValid(productStates.Description, "string")

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = productStates.AssetGradient,
            Lifetime = 1,
            Rotation = -90,
            CornerRadius = CORNER_RADIUS,
            ZIndex = 4,
            Parent = shineParent
        })
    end

    return button:set(scope:ButtonBase({
        Size = props.Size or UDim2.fromOffset(160, 130),
        LayoutOrder = props.LayoutOrder,
        Active = props.Active,
        Interactable = productStates.IsPolicyEligible,
        ZIndex = props.ZIndex,

        [OnEvent("Activated")] = function()
            if not peek(productStates.IsPolicyEligible) then
                return
            end
            shine()

            if props[OnEvent("Activated")] then
                props[OnEvent("Activated")]()
            end
        end,
        [OnEvent("MouseEnter")] = shine,

        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:AssetTooltip({
                AssetStates = productStates,
                ProductStates = productStates
            })
        end,

        Content = {

            scope:ProductIcon({
                Size = scope:Lerp(UDim2.fromOffset(80, 80), UDim2.fromOffset(100, 100), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.45),
                AnchorPoint = Vector2.new(0.5, 0.75),
                Asset = props.Asset,
                IconShine = buttonStates.Hovering,
                ZIndex = 5
            }),

            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.new(0.5, 0, 1, -8),
                AnchorPoint = Vector2.new(0.5, 1),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),
                ZIndex = 10,

                [Children] = {
                    Text = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 0),

                        [Children] = {
                            Text = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = productStates.Name,
                                TextGradient = productStates.AssetGradient,
                                TextSize = 24,
                                TextWrapped = true
                            }),
                            SubText = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasDescription) then
                                    return scope:SplitTextLabel({
                                        Size = UDim2.new(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = productStates.ShortDescription,
                                        TextGradient = productStates.AssetGradient,
                                        TextSize = 16,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        LayoutOrder = 5,
                                        ZIndex = 10
                                    })
                                end
                            end)
                        }
                    }),
                    scope:PriceTag({
                        Price = productStates.Price,
                        Gradient = productStates.AssetGradient,
                        LayoutOrder = 10
                    })
                }
            }),

            InfoButton = if type(props.Asset) == "string"
                then scope:LuckOddsButton({
                    Product = props.Asset,
                    Size = UDim2.fromOffset(26, 26),
                    IconSize = UDim2.fromOffset(16, 16),
                    Position = UDim2.new(1, -6, 0, 6),
                    AnchorPoint = Vector2.new(1, 0),
                    ZIndex = 8
                })
                else nil,

            Styling = {
                PolicyUnavailable = scope:Computed(function(use, scope: typeof(scope))
                    if use(productStates.IsPolicyEligible) then
                        return
                    end
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.2,
                        ZIndex = 60,

                        [Children] = {
                            scope:New "UICorner" { CornerRadius = CORNER_RADIUS },
                            scope:StyledTextLabel({
                                Size = UDim2.new(1, -16, 1, -16),
                                Position = UDim2.fromOffset(8, 8),
                                Text = productStates.PolicyLabel,
                                TextSize = 18,
                                TextWrapped = true,
                                ZIndex = 61
                            })
                        }
                    }
                end),
                InnerStroke = scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Color = Colors.White,
                    Transparency = scope:Lerp(0.75, 0.25, buttonStates.Spring),
                    CornerRadius = CORNER_RADIUS,

                    [Children] = scope:New "UIGradient" {
                        Color = scope:ScrollingGradient({
                            ColorSequence = productStates.AssetGradient
                        }),
                        Rotation = 45
                    }
                }),
                GradientShine = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 0.85,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = CORNER_RADIUS
                        },
                        scope:GradientShine({
                            Color = scope:ScrollingGradient({
                                ColorSequence = productStates.AssetGradient
                            }),
                            Speed = 0.75,
                            Interval = 2,
                            Rotation = -90
                        })
                    }
                },
                InnerStrokeShine = scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Color = Colors.White,
                    CornerRadius = CORNER_RADIUS,

                    [Children] = scope:GradientShine({
                        Color = scope:ScrollingGradient({
                            ColorSequence = productStates.AssetGradient
                        }),
                        Speed = 0.75,
                        Interval = 2,
                        Rotation = -90
                    })
                }),
                OuterStroke = scope:Stroke({
                    Thickness = 3,
                    Inset = 0,
                    Color = Colors.Black,
                    Transparency = 0.25,
                    CornerRadius = CORNER_RADIUS
                }),
                Hovering = scope:Computed(function(use, scope: typeof(scope))
                    if use(buttonStates.Hovering) then
                        return scope:Stroke({
                            Thickness = 2,
                            Inset = -2,
                            Color = Colors.White,
                            Transparency = 0.25,
                            CornerRadius = props.CornerRadius or CORNER_RADIUS
                        })
                    end
                end),
                Owned = scope:Computed(function(use, scope: typeof(scope))
                    if not use(productStates.IsPurchasable) then
                        return scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.5,
                            BackgroundColor3 = Colors.Black,
                            ZIndex = 50,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = CORNER_RADIUS
                                },
                                scope:New "UIListLayout" {
                                    FillDirection = Enum.FillDirection.Vertical,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 0)
                                },
                                scope:New "ImageLabel" {
                                    Size = UDim2.fromOffset(26, 26),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundTransparency = 1,
                                    Image = Images.Icons_26px.Check,
                                    ScaleType = Enum.ScaleType.Fit,
                                    ZIndex = 5,

                                    [Children] = scope:New "UIGradient" {
                                        Color = scope:ScrollingGradient({
                                            ColorSequence = productStates.AssetGradient
                                        })
                                    }
                                },
                                scope:StyledTextLabel({
                                    Size = UDim2.new(1, 0, 0, 20),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Text = "Purchased",
                                    TextGradient = scope:ScrollingGradient({
                                        ColorSequence = productStates.AssetGradient
                                    }),
                                    GradientRotation = 0,
                                    TextSize = 18,
                                    ZIndex = 10
                                })
                            }
                        }
                    end
                end),
                Fill = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 0,
                    BackgroundColor3 = Colors.Black,
                    ZIndex = -10,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = CORNER_RADIUS
                        }
                    }
                },
                Gradient = shineParent:set(scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = scope:Lerp(0.75, 0.5, buttonStates.Spring),
                    ClipsDescendants = true,
                    ZIndex = -9,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = CORNER_RADIUS
                        },
                        scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = productStates.AssetGradient
                            }),
                            Transparency = NumberSequence.new(0.75, 0),
                            Rotation = 90
                        },
                        scope:ScrollingStars({
                            Size = UDim2.fromScale(1, 1),
                            Speed = 1 / 8,
                            Gradient = productStates.AssetGradient,
                            ImageTransparency = 0.5,
                            ShineSpeed = 0.35,
                            ShineInterval = 0.75
                        }),
                        scope:ScrollingStars({
                            Size = UDim2.fromScale(1.25, 1.25),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Speed = 1 / 16,
                            Gradient = productStates.AssetGradient,
                            ImageTransparency = 0.5,
                            ShineSpeed = 0.35,
                            ShineInterval = 0.75
                        })
                    }
                })
            }
        }
    }))
end
