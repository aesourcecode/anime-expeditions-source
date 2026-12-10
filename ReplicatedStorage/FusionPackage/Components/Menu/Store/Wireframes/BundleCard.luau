local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local OfferState = require(script.Parent.OfferState)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(script.Parent.Types)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Checkered = require(Package.Components.Patterns.Checkered),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    BundleArtwork = require(script.Parent.BundleArtwork),
    BundleValue = require(script.Parent.BundleValue),
    Block = require(Package.Components.Base.Block),
    Button = require(Package.Components.Base.Button),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    ProductDecal = require(Package.Components.Menu.Store.ProductDecal),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    CountdownBadge = require(script.Parent.CountdownBadge)
}

export type Properties = Types.Actions & {
    Offer: Types.Offer,
    Featured: boolean?,
    Size: Fusion.UsedAs<UDim2>?,
    LayoutOrder: number?,
    UIScale: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local offer = props.Offer
    local product = offer.ProductStates
    local now = props.Now or Shared.ServerTime
    local featured = props.Featured == true

    -- States
    local pending = scope:Value(false)
    local busy = scope:Or(props.Busy, pending)
    -- soulless would like to remove the raw value/ original price labels local
    -- hasOriginalPrice = scope:Computed(function(use) local price, originalPrice =
    -- use(product.Price), use(product.OriginalPrice) return OfferState.IsFinite(price)
    -- and OfferState.IsFinite(originalPrice) and originalPrice > price end)
    local availability = scope:Computed(function(use)
        return OfferState.Availability(use(offer.StartsAt), use(offer.EndsAt), use(now))
    end)
    local canPurchase = scope:Computed(function(use)
        return props.OnPurchase ~= nil
            and OfferState.CanPurchase(
                use(availability),
                use(product.IsPurchasable),
                use(product.IsPolicyEligible),
                use(product.Price),
                use(product.ProductId),
                use(busy)
            )
    end)
    local canGift = scope:Computed(function(use)
        return props.OnGift ~= nil
            and use(offer.CanGift) ~= false
            and OfferState.CanPurchase(
                use(availability),
                true,
                use(product.IsPolicyEligible),
                use(product.Price),
                use(product.GiftProductId),
                use(busy)
            )
    end)
    local buyText = scope:Computed(function(use)
        if use(busy) then
            return "Please Wait"
        end
        if use(availability) == "Ended" then
            return "Ended"
        end
        if use(availability) == "Upcoming" then
            return "Soon"
        end
        if use(product.IsPolicyEligible) == false then
            return "Unavailable"
        end
        if use(product.IsPurchasable) == false then
            return "Sold Out"
        end
        if not OfferState.IsFinite(use(product.Price)) then
            return "Loading"
        end
        return "Buy"
    end)

    -- Callbacks
    local nextRequest = 0
    local alive = true
    table.insert(scope, function()
        alive = false
    end)
    local function dispatch(callback, allowed, productId)
        if not callback or not peek(allowed) or os.clock() < nextRequest then
            return
        end
        nextRequest = os.clock() + 0.35
        pending:set(true)
        local success, message = pcall(callback, peek(product.Asset), peek(productId))
        if alive then
            pending:set(false)
        end
        if not success then
            warn(message)
        end
    end
    local function purchase()
        dispatch(props.OnPurchase, canPurchase, product.ProductId)
    end
    local function gift()
        dispatch(props.OnGift, canGift, product.GiftProductId)
    end
    local function preview()
        if props.OnPreview and not peek(busy) then
            props.OnPreview(peek(product.Asset), peek(product.ProductId))
        end
    end

    -- soulless would like to remove the raw value/ original price labels local function
    -- originalPrice(scope) return scope:StyledTextLabel { Name = "OriginalPrice",
    -- AutomaticSize = Enum.AutomaticSize.XY, Position = UDim2.new(1, -8, 0, 0),
    -- AnchorPoint = Vector2.new(1, 0.5), Visible = hasOriginalPrice, Text =
    -- scope:Computed(function(use) return
    -- `{Utils.formatNumber(use(product.OriginalPrice) or 0)}{Constants.Robux}` end),
    -- TextSize = 20, TextTransparency = 0.2,
    --
    --      [Children] = scope:New "Frame" {
    --          Size = UDim2.new(1, 12, 0, 2),
    --          Position = UDim2.fromScale(0.5, 0.5),
    --          AnchorPoint = Vector2.new(0.5, 0.5),
    --          Rotation = 5,
    --          BackgroundColor3 = Colors.DeepRed,
    --          BorderSizePixel = 0,
    --      },
    --  } end

    local function footer(scope)
        return scope:Block({
            Name = "OfferFooter",
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Padding = UDim.new(0, 14),
            LayoutOrder = 40,

            [Children] = {
                scope:StyledTextLabel({
                    Name = "PurchaseLimit",
                    Size = UDim2.new(1, 0, 0, 18),
                    Visible = product.HasPurchaseLimit,
                    Text = scope:Computed(function(use)
                        return `Purchases Left: {math.max(use(product.PurchasesLeft) or 0, 0)}`
                    end),
                    TextSize = 18,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                }),
                Actions = scope:Block({
                    Size = UDim2.new(1, 0, 0, 52),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:PrimaryButton({
                            Name = "PreviewContents",
                            Visible = not featured,
                            Size = UDim2.fromOffset(48, 52),
                            Icon = Images.Icons_26px.Eye,
                            IconSize = UDim2.fromOffset(26, 26),
                            Gradient = Colors.Gradients.Grey,
                            Disabled = scope:Or(busy, props.OnPreview == nil),

                            [Keys.Tooltip] = "Preview Contents",
                            [OnEvent("Activated")] = preview
                        }),
                        scope:PrimaryButton({
                            Name = "Gift",
                            Size = UDim2.fromOffset(48, 52),
                            Icon = Images.Icons_26px.Gift,
                            IconSize = UDim2.fromOffset(26, 26),
                            Gradient = Colors.Gradients.Purple,
                            Disabled = scope:Not(canGift),
                            Visible = offer.CanGift,
                            LayoutOrder = 10,

                            [Keys.Tooltip] = "Gift Player",
                            [OnEvent("Activated")] = gift
                        }),
                        scope:BuyButton({
                            Name = "Purchase",
                            Size = UDim2.fromOffset(if featured then 256 else 220, 52),
                            Price = product.Price,
                            Currency = "Robux",
                            TextSize = 22,
                            BuyText = buyText,
                            Disabled = scope:Not(canPurchase),
                            LayoutOrder = 20,
                            -- soulless would like to remove the raw value/ original price
                            -- labels Overlay = originalPrice(scope),

                            [Children] = if not featured
                                then scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill }
                                else nil,
                            [OnEvent("Activated")] = purchase
                        })
                    }
                })
            }
        })
    end

    local artWidth = if featured then 0.26 else 0.42
    return scope:ThemedBlock({
        Name = "Offer_" .. offer.Key,
        Size = scope:Computed(function(use)
            local size = use(props.Size) or UDim2.fromScale(1, 0)
            return UDim2.new(size.X.Scale, size.X.Offset, 0, if featured then 280 else 360)
        end),
        AutomaticSize = Enum.AutomaticSize.Y,
        FillDirection = Enum.FillDirection.Horizontal,
        Theme = "Outlined",
        Gradient = product.AssetGradient,
        GradientRotation = 90,
        BackgroundTransparency = 0,
        StrokeTransparency = 0.1,
        CornerRadius = UDim.new(0, 8),
        LayoutOrder = props.LayoutOrder,

        Content = {
            if featured
                then scope:New "Frame" {
                    Name = "ArtworkSpace",
                    Size = UDim2.fromScale(artWidth, 0),
                    BackgroundTransparency = 1
                }
                else nil,
            Copy = scope:Block({
                Name = "OfferCopy",
                Size = UDim2.new(if featured then 0.55 else 1 - artWidth, 0, 0, if featured then 280 else 360),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 10),
                VerticalAlignment = Enum.VerticalAlignment.Top,
                LayoutOrder = 10,
                ZIndex = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, if featured then 56 else 16),
                        PaddingLeft = UDim.new(0, if featured then 24 else 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:StyledIconLabel({
                        Name = "OfferBadge",
                        Size = UDim2.fromOffset(0, 28),
                        Text = if featured
                            then "Featured Bundle"
                            else scope:Fallback(offer.Badge, product.Tag, "Bundle"),
                        TextSize = 18,
                        Theme = "Outlined",
                        Gradient = offer.BadgeGradient or product.AssetGradient,
                        BackgroundTransparency = 0
                    }),
                    Identity = scope:Button({
                        Name = "OpenOffer",
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        DisableScaling = true,
                        Interactable = canPurchase,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = purchase,

                        Content = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 4),

                            [Children] = {
                                -- Glow follows the label bounds; keep the title
                                -- content-sized and unwrapped.
                                scope:GlowTextLabel({
                                    Name = "OfferTitle",
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = product.Name,
                                    TextSize = if featured then 36 else 30,
                                    TextGradient = product.AssetGradient,
                                    TextWrapped = false,
                                    TextXAlignment = Enum.TextXAlignment.Left
                                }),
                                scope:StyledTextLabel({
                                    Name = "Description",
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = product.Description,
                                    TextSize = 18,
                                    TextWrapped = true,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    TextTransparency = 0.1,
                                    LayoutOrder = 10
                                })
                            }
                        })
                    }),
                    Rewards = if not featured
                        then scope:BlackVirtualScroller({
                            Name = "Rewards",
                            Rewards = product.Rewards,
                            ItemHeight = 80,
                            SlotSize = 80,
                            ItemPadding = 6,
                            UIScale = props.UIScale,
                            ScrollBarImageColor3 = scope:KeyOf(product.AssetGradient, "Keypoints", 1, "Value"),
                            ScrollBarThickness = 4,
                            ScrollingDirection = Enum.ScrollingDirection.X,
                            ScrollingFrameConstructor = Components.RewardScroller,
                            HorizontalPadding = UDim.new(0, 8),
                            VerticalPadding = UDim.new(0, 8),
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8),
                            PaddingLeft = UDim.new(0, 8),
                            PaddingRight = UDim.new(0, 8),
                            BypassesLimit = true,
                            LayoutOrder = 20
                        })
                        else nil,
                    Spacer = scope:New "Frame" {
                        Size = UDim2.new(),
                        Visible = not featured,
                        BackgroundTransparency = 1,
                        LayoutOrder = 30,

                        [Children] = scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill }
                    },
                    Footer = footer(scope)
                }
            })
        },
        Styling = {
            Surface = scope:RoundFrame({
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.White,
                BackgroundTransparency = 0.25,
                CornerRadius = UDim.new(0, 8),
                ZIndex = 1,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = product.AssetGradient,
                        Transparency = NumberSequence.new(1, 0.4),
                        Rotation = 90
                    },
                    scope:Checkered({
                        ImageTransparency = 0.83,
                        [Children] = scope:New "UICorner" { CornerRadius = UDim.new(0, 8) }
                    })
                }
            }),
            RewardPattern = scope:New "CanvasGroup" {
                Name = "RewardPattern",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                GroupTransparency = 0.86,
                ZIndex = 5,

                [Children] = {
                    scope:New "UICorner" { CornerRadius = UDim.new(0, 8) },
                    scope:Block({
                        Name = "RewardPatternRow",
                        Size = UDim2.new(1, -180, 0, 220),
                        Position = UDim2.new(0, 90, 0.5, 0),
                        AnchorPoint = Vector2.new(0, 0.5),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(),

                        [Children] = scope:ForPairs(
                            product.BackgroundRewards,
                            function(use, scope: typeof(scope), index, asset)
                                return index,
                                    scope:New "Frame" {
                                        Name = "RewardPatternCell",
                                        Size = UDim2.fromOffset(160, 160),
                                        BackgroundTransparency = 1,
                                        LayoutOrder = index,

                                        [Children] = {
                                            scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Shrink },
                                            scope:AssetIcon({
                                                Name = "PatternIcon",
                                                Asset = asset,
                                                -- The padded image overlaps its layout
                                                -- cell, as in the native BundleButton.
                                                Size = UDim2.fromOffset(
                                                    if featured then 220 else 160,
                                                    if featured then 220 else 160
                                                ),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                Rotation = if index % 2 == 0 then 18 else -18,
                                                HideText = true,
                                                HasShadow = false,
                                                OnContentConstructed = function(contentScope, content)
                                                    -- Preserve native image size; apply
                                                    -- rotation only to the outer
                                                    -- container.
                                                    contentScope:Hydrate(content) { Rotation = 0 }
                                                end,

                                                [Children] = scope:New "UIAspectRatioConstraint" { AspectRatio = 1 }
                                            })
                                        }
                                    }
                            end
                        )
                    })
                }
            },
            BackgroundRewards = if featured
                then scope:ProductDecal({
                    ProductStates = product,
                    Size = UDim2.fromScale(0.24, 1),
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    ZIndex = 10
                })
                else nil
        },
        Overlay = {
            Artwork = scope:BundleArtwork({
                ProductStates = product,
                Featured = featured,
                Interactable = canPurchase,
                OnActivated = purchase,
                Size = UDim2.fromScale(artWidth, 1),
                Position = UDim2.fromScale(if featured then 0 else 1, 0),
                AnchorPoint = if featured then Vector2.zero else Vector2.xAxis
            }),
            Timer = scope:Block({
                Name = "OfferTimer",
                Size = UDim2.new(0, 0, 0, 36),
                AutomaticSize = Enum.AutomaticSize.X,
                Position = UDim2.new(1, -12, 0, 12),
                AnchorPoint = Vector2.xAxis,
                ZIndex = 40,

                [Children] = scope:CountdownBadge({
                    StartsAt = offer.StartsAt,
                    EndsAt = offer.EndsAt,
                    Now = now
                })
            }),
            Value = if featured
                then scope:BundleValue({
                    ProductStates = product,
                    Position = UDim2.new(1, -28, 0, 64),
                    AnchorPoint = Vector2.xAxis
                })
                else nil
        }
    })
end
