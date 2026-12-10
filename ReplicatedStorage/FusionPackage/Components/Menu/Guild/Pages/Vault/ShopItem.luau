local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local GuildShopItemProcessor = require(Package.Components.Processors.Guild.GuildShopItem)
local Components = {
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StyledFrame = require(Package.Components.Menu.Guild.Frame)
}

type Properties = {
    GuildStates: GuildProcessor.State,
    ShopItemStates: GuildShopItemProcessor.State,
    OnPurchase: (() -> ())?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(props, DefaultProperties)
    local shopItemStates = props.ShopItemStates
    local guildStates = props.GuildStates

    local hasDescription = scope:IsValid(shopItemStates.Description)
    local hasStock = scope:IsValid(shopItemStates.MaxStock)

    return scope:StyledBlock({
        Size = UDim2.new(1, 0, 0, 80),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},

                    scope:StyledBlock({
                        Size = UDim2.fromOffset(48, 48),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        Content = {
                            scope:Icon_26px({
                                Icon = shopItemStates.Icon
                            })
                        },
                        Styling = scope:StyledFrame({
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.5,
                            StrokeColor3 = Colors.DarkGray,
                            StrokeTransparency = 0,
                            CornerRadius = UDim.new(0, 6)
                        })
                    })
                }
            },
            Text = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 2),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 2)
                    },
                    Name = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = shopItemStates.DisplayName,
                        TextSize = 22,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true,
                        LayoutOrder = 10
                    }),
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasDescription) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local description = use(shopItemStates.Description)
                                    return `{description}`
                                end),
                                TextSize = 18,
                                TextTransparency = 0.5,
                                TextTruncate = Enum.TextTruncate.AtEnd,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 10
                            })
                        end
                    end)
                }
            }),
            Stock = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasStock) then
                    return
                end

                return scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.X,
                    VerticalAlignment = Enum.VerticalAlignment.Center,

                    [Children] = {
                        scope:DarkGrayLabel({
                            Size = UDim2.fromOffset(160, 0),
                            Label = "Stock",
                            Text = scope:Output(
                                string.format,
                                "%i / %i",
                                shopItemStates.Stock,
                                shopItemStates.MaxStock
                            )
                        })
                    }
                })
            end),
            Buy = scope:BuyButton({
                Size = UDim2.new(0, 200, 1, 0),
                Price = shopItemStates.Price,
                Currency = "Gold",
                CurrencyAmount = guildStates.VaultGold,
                TextSize = 22,

                Disabled = scope:Or(
                    scope:Not(guildStates.LocalMemberStates.CanBuy),
                    scope:IsLessThan(shopItemStates.Stock, 1)
                ),
                LayoutOrder = 30,

                [OnEvent("Activated")] = props.OnPurchase
            })
        },
        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Colors.DarkerGray,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }
        }
    })
end
