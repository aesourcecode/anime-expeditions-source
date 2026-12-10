local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(Package.Components.Processors.ShopDirectory.Catalog)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local ShopDirectory = require(Package.Components.Processors.ShopDirectory)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Button = require(Package.Components.Base.Button),
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    AssetData = require(Package.Components.Processors.Asset.AssetData),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Stroke = require(Package.Components.Base.Stroke),
    Checkered = require(Package.Components.Patterns.Checkered),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ShopBuyAllButton = require(Package.Components.Shop.ShopBuyAllButton)
}

export type Properties = {
    Entry: ShopDirectory.Entry,
    OnOpen: (ShopDirectory.Entry) -> (),
    OnFavorite: (ShopDirectory.Entry) -> (),
    ItemProcessor: any?,
    OnPurchase: ((string, string, number, number) -> boolean?)?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Shop Identity
    local entry = props.Entry
    local shopStates = entry.ShopStates
    local unavailable = scope:Not(entry.Available)
    local gradient = scope:Switch(unavailable)({
        [false] = scope:Fallback(shopStates.Gradient, Colors.Gradients.Gold),
        [true] = Colors.Gradients.Grey
    })
    local currencyName = scope:Computed(function(use)
        local currency = use(shopStates.Currency)
        return currency and Dependencies.Information:GetAssetDisplayName(currency) or ""
    end)
    local previewItems = scope:Computed(function(use)
        local assets = use(Dependencies.Assets) or {}
        local featuredAsset = use(shopStates.FeaturedAsset)
        local seen, output = {}, {}
        for _, item in use(shopStates.Items) do
            local asset = item.Name
            local info = assets[asset]
            local image = info and (info.Icon or info.Image)
            local isIllustration = info and (info.Type == "Item" or info.Type == "Music")
            if
                asset ~= featuredAsset
                and not seen[asset]
                and isIllustration
                and type(image) == "string"
                and image ~= ""
            then
                seen[asset] = true
                table.insert(output, asset)
                if #output == 4 then
                    break
                end
            end
        end
        return output
    end)
    local serverTime = scope:ServerTime()
    local summary = scope:Computed(function(use)
        local count = #use(shopStates.Items)
        local parts = { `{count} {if count == 1 then "Item" else "Items"}` }
        local event = use(entry.EventStates)
        local eventText = event and use(event.TimerText)
        if eventText and eventText ~= "Permanent" then
            table.insert(parts, eventText)
        elseif not event and entry.DataKey == "EventShop" then
            table.insert(parts, "Schedule Unavailable")
        end
        local now = use(serverTime)
        local restockAt = Catalog.RestockAt(use(shopStates.RestockTime), now)
        if restockAt then
            table.insert(parts, "Restocks in " .. Utils.formatTime(restockAt - now, 2, "Short"))
        end
        return table.concat(parts, " • ")
    end)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, 25)
    local cornerRadius = UDim.new(0, 8)
    local previewCornerRadius = UDim.new(0, 6)
    local iconTransparency = scope:Switch(unavailable)({
        [false] = 0,
        [true] = 0.5
    })

    -- Callbacks
    local function open()
        if peek(entry.Available) then
            props.OnOpen(entry)
        end
    end

    return button:set(scope:Button({
        Name = "Shop_" .. entry.Id,
        Size = UDim2.fromScale(1, 1),
        DisableScaling = true,

        [OnEvent("Activated")] = open,

        Content = scope:ThemedBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Theme = "Outlined",
            Gradient = gradient,
            BackgroundTransparency = 0,
            StrokeTransparency = scope:Lerp(0.25, 0, buttonStates.HoverSpring),
            CornerRadius = cornerRadius,
            Padding = UDim.new(0, 8),

            Content = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12),
                    PaddingLeft = UDim.new(0, 14),
                    PaddingRight = UDim.new(0, 14)
                },
                Header = scope:Block({
                    Name = "ShopHeader",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 4),

                    [Children] = {
                        Identity = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Top,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                Labels = scope:Block({
                                    -- Reserve the favorite button and gap before wrapping
                                    -- text.
                                    Size = UDim2.new(1, -44, 0, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Padding = UDim.new(0, 0),

                                    [Children] = {
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = entry.Name,
                                            TextSize = 24,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextWrapped = true
                                        }),
                                        Summary = scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = summary,
                                            TextSize = 18,
                                            TextWrapped = true,
                                            RichText = false,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextTransparency = 0.15,
                                            LayoutOrder = 10
                                        })
                                    }
                                }),
                                Favorite = scope:PrimaryButton({
                                    Name = "Favorite_" .. entry.ShopKey,
                                    Size = UDim2.fromOffset(36, 36),
                                    Icon = Images.Icons_26px.Star,
                                    IconSize = UDim2.fromOffset(22, 22),
                                    Text = "",
                                    PaddingLeft = UDim.new(0, 6),
                                    PaddingRight = UDim.new(0, 6),
                                    Gradient = scope:Switch(entry.Favorited)({
                                        [true] = Colors.Gradients.Gold,
                                        [false] = Colors.Gradients.DarkGrey
                                    }),
                                    Outlined = entry.Favorited,
                                    LayoutOrder = 10,

                                    [Keys.Tooltip] = scope:Switch(entry.Favorited)({
                                        [true] = "Unfavorite Shop",
                                        [false] = "Favorite Shop"
                                    }),
                                    [OnEvent("Activated")] = function()
                                        props.OnFavorite(entry)
                                    end
                                })
                            }
                        })
                    }
                }),
                Showcase = scope:New "Frame" {
                    Name = "Showcase",
                    Size = UDim2.fromScale(1, 0),
                    BackgroundTransparency = 1,
                    ClipsDescendants = true,
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
                        scope:New "UICorner" { CornerRadius = previewCornerRadius },
                        Backdrop = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.2,
                            BackgroundColor3 = Colors.White,
                            ZIndex = -10,

                            [Children] = {
                                scope:New "UICorner" { CornerRadius = previewCornerRadius },
                                scope:New "UIGradient" {
                                    Color = gradient,
                                    Transparency = NumberSequence.new(1, 0.35),
                                    Rotation = 90
                                },
                                scope:Checkered({
                                    ImageTransparency = 0.88,
                                    TileSize = UDim2.fromOffset(12, 12)
                                })
                            }
                        },
                        Outline = scope:Stroke({
                            Thickness = 2,
                            Inset = 2,
                            Color = Colors.White,
                            Transparency = 0.8,
                            CornerRadius = previewCornerRadius,
                            ZIndex = 10
                        }),
                        OuterStroke = scope:Stroke({
                            Thickness = 2,
                            Inset = 1,
                            Color = Colors.Black,
                            CornerRadius = previewCornerRadius,
                            ZIndex = 9
                        }),
                        Featured = scope:Computed(function(use, scope: typeof(scope))
                            local asset = use(shopStates.FeaturedAsset)
                            if asset then
                                local assetStates = scope:AssetData({ Asset = asset })
                                if use(assetStates.Type) == "Unit" then
                                    local unitStates = scope:UnitProcessor({ Asset = asset, AssetStates = assetStates })
                                    return scope:ModelDisplay({
                                        Size = UDim2.fromScale(1, 1),
                                        Model = unitStates.Model,
                                        ModelOffset = unitStates.ViewportOffset,
                                        CornerRadius = previewCornerRadius,
                                        CameraDistance = 4.2,
                                        HorizontalFieldOfView = 60,
                                        CameraRotation = 0.1,
                                        CameraOffset = Vector3.new(0, 1, 0),
                                        ImageTransparency = iconTransparency,
                                        GradientTransparency = NumberSequence.new(0),
                                        HasShadow = false,
                                        IntroSpring = scope:Intro(12)
                                    })
                                end
                                return scope:AssetIcon({
                                    Size = UDim2.fromScale(0.75, 1.35),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Asset = asset,
                                    HideText = true,
                                    CameraDistance = 9,
                                    CameraRotation = 0.1,
                                    CameraOffset = Vector3.new(0, 1, 0),
                                    ImageTransparency = iconTransparency
                                })
                            end
                        end),
                        Merchandise = scope:ForPairs(previewItems, function(use, scope: typeof(scope), index, asset)
                            local random = Random.new(index + 5)
                            local size = random:NextNumber(72, 90)
                            local bottom = random:NextNumber(20, 32)
                            local rotation = random:NextNumber(8, 24) * (if index % 2 == 0 then 1 else -1)
                            return index,
                                scope:AssetIcon({
                                    Size = UDim2.fromOffset(size, size),
                                    Position = scope:Computed(function(use)
                                        local count = #use(previewItems)
                                        local x = if count == 1 then 0.5 else 0.14 + (index - 1) / (count - 1) * 0.72
                                        return UDim2.new(x, 0, 1, bottom - size / 2)
                                    end),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Rotation = rotation,
                                    Asset = asset,
                                    HideText = true,
                                    ImageTransparency = iconTransparency,
                                    ZIndex = 5 + index
                                })
                        end)
                    }
                },
                Information = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 4),
                    LayoutOrder = 20,

                    [Children] = {
                        Currency = scope:Block({
                            Size = UDim2.new(1, 0, 0, 24),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 6),

                            [Children] = {
                                scope:AssetIcon({
                                    Asset = shopStates.Currency,
                                    Size = UDim2.fromOffset(24, 24),
                                    HideText = true
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(0, 1),
                                    Text = currencyName,
                                    TextSize = 18,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    LayoutOrder = 10,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }
                        })
                    }
                }),
                Actions = scope:Block({
                    Size = UDim2.new(1, 0, 0, 44),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 30,

                    [Children] = {
                        Open = scope:PrimaryButton({
                            Name = "Open_" .. entry.ShopKey,
                            Size = UDim2.new(0.5, -4, 1, 0),
                            Text = "Open Shop",
                            TextSize = 20,
                            Gradient = gradient,
                            Disabled = unavailable,

                            [OnEvent("Activated")] = open
                        }),
                        BuyAll = scope:ShopBuyAllButton({
                            Size = UDim2.new(0.5, -4, 1, 0),
                            TextSize = 20,
                            ShopStates = shopStates,
                            ItemProcessor = props.ItemProcessor,
                            Gradient = Colors.Gradients.Grey,
                            Disabled = unavailable,
                            ShowWhenUnavailable = true,
                            LayoutOrder = 10,
                            OnPurchase = props.OnPurchase and function(index, amount)
                                return props.OnPurchase(entry.DataKey, entry.ShopKey, index, amount)
                            end
                        })
                    }
                })
            },
            Overlay = scope:HoverStroke({
                Hovering = buttonStates.Hovering,
                CornerRadius = cornerRadius
            })
        })
    }))
end
