local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    VaultLabel = require(Package.Components.Menu.Guild.Pages.Vault.VaultLabel),
    ShopItem = require(Package.Components.Menu.Guild.Pages.Vault.ShopItem),
    EditNamePrompt = require(Package.Components.Menu.Guild.Pages.Vault.EditNamePrompt),
    EditColorPrompt = require(Package.Components.Menu.Guild.Pages.Vault.EditColorPrompt),
    EditMottoPrompt = require(Package.Components.Menu.Guild.Pages.Vault.EditMottoPrompt),
    EditIconPrompt = require(Package.Components.Menu.Guild.Pages.Vault.EditIconPrompt),
    PurchasePrompt = require(Package.Components.Menu.Guild.Pages.Vault.PurchasePrompt),
    VaultDonationPrompt = require(Package.Components.Menu.Guild.Pages.Vault.VaultDonationPrompt),
    GuildShopProcessor = require(Package.Components.Processors.Guild.GuildShop),
    GuildShopItemProcessor = require(Package.Components.Processors.Guild.GuildShopItem)
}

type Properties = {
    GuildStates: GuildProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(0, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 12),
    LayoutOrder = 10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local guildStates = props.GuildStates

    -- States
    local shopStates = scope:GuildShopProcessor({
        GuildStates = guildStates
    })
    local productPrompts = {
        Default = Components.PurchasePrompt,
        EditGuildName = Components.EditNamePrompt,
        EditGuildColor = Components.EditColorPrompt,
        EditGuildMotto = Components.EditMottoPrompt,
        EditGuildIcon = Components.EditIconPrompt
    }

    -- Styling
    local intro = scope:Intro(12)
    local gradient = props.Gradient

    -- Functions
    local function onProductPurchase(productId: string)
        local promptConstructor = productPrompts[productId] or productPrompts.Default

        promptConstructor(scope, {
            GuildStates = guildStates,
            ProductId = productId,
            OnConfirm = function(...)
                Actions.PurchaseGuildProduct(productId, ...)
            end
        })
    end
    local function promptDonation()
        scope:VaultDonationPrompt({
            GuildStates = guildStates,
            OnConfirm = function(amount: number)
                Actions.DonateToGuildVault("Gold", amount)
            end
        })
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(0, 12), intro),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },

            Vault = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:VaultLabel({
                        GuildStates = guildStates,
                        OnDonate = promptDonation
                    }),
                    GoldWarning = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Warning: Any donated gold cannot be retrieved!",
                        TextSize = 20,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextTransparency = 0.5,
                        TextXAlignment = Enum.TextXAlignment.Right,
                        LayoutOrder = 5,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),

            ShopHeader = scope:Block({
                Size = UDim2.new(1, 0, 0, 18),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                LayoutOrder = 10,

                [Children] = scope:GlowTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = "Vault Shop",
                    TextSize = 28,
                    TextGradient = gradient,
                    StrokeColor = guildStates.StrokeColor,
                    GlowGradient = guildStates.GlowGradient,
                    GradientRotation = 90
                })
            }),

            Shop = scope:DarkGrayScrollingFrame({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                BackgroundTransparency = 1,
                LayoutOrder = 30,

                Content = {
                    scope:ForPairs(shopStates.Products, function(use, scope: typeof(scope), index: number, productInfo)
                        return index,
                            scope:ShopItem({
                                GuildStates = guildStates,
                                ShopItemStates = scope:GuildShopItemProcessor({
                                    GuildStates = guildStates,
                                    Info = productInfo
                                }),

                                OnPurchase = function()
                                    onProductPurchase(productInfo.ProductId)
                                end
                            })
                    end)
                },
                Overlay = {
                    NoPermission = scope:Computed(function(use, scope: typeof(scope))
                        if not use(guildStates.LocalMemberStates.CanBuy) then
                            return {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.DarkerGray,
                                    BackgroundTransparency = 0.5,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(0, 8)
                                        }
                                    }
                                },
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.Black,
                                    BackgroundTransparency = 0.75,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(0, 8)
                                        }
                                    }
                                },
                                scope:Block({
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 4),

                                    [Children] = {
                                        scope:Icon_26px({
                                            Icon = Images.Icons_26px.Close
                                        }),
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "No Permission",
                                            TextSize = 24
                                        }),
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = "Only Guild Owners can buy from the Vault Shop!",
                                            TextSize = 18,
                                            TextTransparency = 0.5,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                        })
                                    }
                                })
                            }
                        end
                    end)
                },

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            })
        }
    }))
end
