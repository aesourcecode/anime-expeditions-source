local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

const DEFAULT_CURRENCY_PRODUCTS = {
    "GemPack1",
    "GemPack2",
    "GemPack4",
    "GemPack6"
}

local Menu = require(Package.Components.Base.Menu)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    BannerProcessor = require(Package.Components.Processors.Banner),
    SettingProcessor = require(Package.Components.Processors.Setting),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    AmountPrompt = require(Package.Components.Prompts.Amount),
    BannerBackground = require(script.BannerBackground),
    BannerButton = require(script.BannerButton),
    BannerTimer = require(script.BannerTimer),
    BannerAsset = require(script.BannerAsset),
    PityBar = require(script.PityBar),
    ProductButton = require(script.ProductButton),
    AutoSellSettings = require(script.AutoSellSettings),
    BannerRates = require(script.BannerRates),
    SummonBuffs = require(script.SummonBuffs),
    SummonButton = require(script.SummonButton)
}

export type Properties = Menu.Properties & {
    SelectedBanner: Fusion.UsedAs<string>?,
    Banners: Fusion.UsedAs<{ string }>?,
    StackOrder: number?
}
local DefaultProperties: Properties = {
    Size = Constants.Size.Menu + UDim2.fromOffset(120, 0),
    Title = "Summon",
    HeaderIcon = Images.MenuIcons.Summon,
    StackOrder = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local _osTime = scope:ServerTime()
    local selectedBanner = scope:Value()
    local _summonMaxStates = scope:SettingProcessor("SummonMax")

    -- For event banners, only show banner if IsBannerVisible returns true
    local visibleEventBanners = scope:Computed(function(use)
        local events = use(Shared.Events) or {}
        local playerData = use(Dependencies.PlayerData)
        local output = {}

        for bannerId, eventInfo in events do
            local eventInfo = use(eventInfo) or {}
            if not eventInfo.IsBannerVisible then
                continue
            end

            if eventInfo:IsBannerVisible(playerData) then
                output[bannerId] = true
            end
        end
        return output
    end)
    -- Compile a set of visible banner ids to display as buttons
    local orderedBanners = scope:Freeze(scope:Computed(function(use)
        local visibleEventBanners = use(visibleEventBanners)
        local bannerData = use(Dependencies.BannerData) or {}
        local banners = use(props.Banners)
        local output = {}

        for bannerId, value in bannerData do
            local bannerInfo = value.BannerInfo or {}
            if bannerInfo.Hidden or bannerInfo.HideFromMenu then
                continue
            end
            if bannerInfo.Event and not visibleEventBanners[bannerId] then
                continue
            end
            if banners and not table.find(banners, bannerId) then
                continue
            end

            table.insert(output, bannerId)
        end
        table.sort(output, function(a, b)
            local infoA = bannerData[a].BannerInfo or {}
            local infoB = bannerData[b].BannerInfo or {}

            local orderA = infoA.LayoutOrder or 0
            local orderB = infoB.LayoutOrder or 0

            if orderA ~= orderB then
                return orderA < orderB
            end
            return a < b
        end)
        return output
    end))

    local bannerStates = scope:BannerProcessor({
        Banner = selectedBanner
    })
    local orderedPityKeys = scope:Computed(function(use, scope: typeof(scope))
        local pity = use(bannerStates.Pity) or {}
        local output = {}

        for pityKey in pity do
            table.insert(output, pityKey)
        end
        table.sort(output, function(a, b)
            local requiredPityA = pity[a]
            local requiredPityB = pity[b]

            if requiredPityA ~= requiredPityB then
                return requiredPityA < requiredPityB
            end
            return a < b
        end)
        return output
    end)

    scope:Observer(props.SelectedBanner):onBind(function()
        local selection = peek(props.SelectedBanner) or "Standard"
        selectedBanner:set(selection)
    end)
    scope:Observer(orderedBanners):onChange(function()
        local orderedBanners = peek(orderedBanners)
        if table.find(orderedBanners, peek(selectedBanner)) then
            return
        end

        local toSelect = orderedBanners[1]
        if toSelect then
            selectedBanner:set(orderedBanners[1])
        else
            Actions.ToggleMenu("Summon", false)
        end
    end)

    -- Products
    local currencyProducts = scope:TKeyOf(bannerStates.Info, { "CurrencyProducts" }, DEFAULT_CURRENCY_PRODUCTS)

    -- Navigation
    local singleButton = scope:Value()
    local maxButton = scope:Value()
    local bannerButton = scope:Value()
    local _isNavigating = scope:IsEqual(Shared.UINavigation, "SummonBanner")

    -- Styling
    local intro = scope:Intro(12)

    scope:Observer(selectedBanner):onChange(function()
        intro:setPosition(0)
    end)

    -- Music
    Actions.SetMusic("Music", "SummonMusic")
    table.insert(scope, Actions.ResetMusic)

    -- Functions
    local function promptAutoSellSettings()
        scope:AutoSellSettings({
            BannerName = bannerStates.Name,
            Gradient = bannerStates.Gradient,
            Rates = bannerStates.Rates,
            Settings = scope:KeyOf(Dependencies.PlayerData, "Settings", "AutoSell", selectedBanner),
            StackOrder = props.StackOrder + 10,

            OnChange = function(rarity: string, isShiny: boolean, newValue: boolean)
                Actions.ToggleAutoSell(peek(selectedBanner), rarity, isShiny, newValue)
            end
        })
    end
    local function promptBannerRates()
        scope:BannerRates({
            BannerStates = bannerStates,
            StackOrder = props.StackOrder + 10
        })
    end
    local function purchaseProduct(product: string)
        Actions.StorePurchaseProduct(product)
    end

    return scope:Menu(Utils.merge(props, {
        Gradient = bannerStates.Gradient,

        OnClose = function()
            if props.OnClose then
                props.OnClose()
            end
            Actions.ToggleMenu("Summon", false)
        end,

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 12),

            [Children] = scope:ForPairs(
                scope:StableKeys(orderedBanners),
                function(use, scope: typeof(scope), index: number)
                    local bannerId = scope:KeyOf(orderedBanners, index)
                    local button = scope:BannerButton({
                        Banner = bannerId,
                        Selected = scope:IsEqual(selectedBanner, bannerId),

                        [OnEvent("Activated")] = function()
                            selectedBanner:set(peek(bannerId))
                        end
                    })

                    local function updateNavigationButton()
                        local selectedBanner = peek(props.SelectedBanner) or peek(selectedBanner)
                        if selectedBanner == peek(bannerId) then
                            bannerButton:set(button)
                        end
                    end
                    scope:Observer(props.SelectedBanner):onChange(updateNavigationButton)
                    scope:Observer(bannerId):onBind(updateNavigationButton)

                    return index, button
                end
            )
        }),

        [Children] = {
            Navigation = scope:Computed(function(use, scope: typeof(scope))
                if use(Shared.UINavigation) ~= "SummonBanner" then
                    return
                end

                local navigationBanner = use(props.SelectedBanner) or use(selectedBanner)
                local selectedBanner = use(selectedBanner)
                local highlightedButtons

                if selectedBanner ~= navigationBanner then
                    highlightedButtons = { bannerButton }
                else
                    highlightedButtons = { singleButton, maxButton }
                end

                scope:HighlightInput({
                    GuiObjects = highlightedButtons
                })
            end),

            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            Left = scope:StyledBlock({
                Size = UDim2.new(0, 320, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                BackgroundColor3 = Color3.fromRGB(32, 32, 32),
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 12),
                ZIndex = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Products = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),
                        Wraps = true,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:ForPairs(
                                currencyProducts,
                                function(use, scope: typeof(scope), index: number, product: string)
                                    return index,
                                        scope:ProductButton({
                                            Size = UDim2.new(0.5, -4, 0, 111),
                                            Asset = product,
                                            LayoutOrder = index,

                                            [OnEvent("Activated")] = function()
                                                purchaseProduct(product)
                                            end
                                        })
                                end
                            ),
                            scope:ForPairs({
                                "LuckPotionProduct",
                                "SuperLuckPotionProduct",
                                "VipGamepass",
                                "ShinyHunterGamepass"
                            }, function(
                                use,
                                scope: typeof(scope),
                                index: number,
                                product: string
                            )
                                return index,
                                    scope:ProductButton({
                                        Size = UDim2.new(0.5, -4, 0, 111),
                                        Asset = product,
                                        LayoutOrder = 100 + index,

                                        [OnEvent("Activated")] = function()
                                            purchaseProduct(product)
                                        end
                                    })
                            end)
                        }
                    }),
                    Actions = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Vertical,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 100,

                        [Children] = {
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 52),
                                Text = "Rates",
                                TextSize = 22,
                                Gradient = Colors.Gradients.Grey,
                                Disabled = scope:Not(bannerStates.HasBanner),

                                [OnEvent("Activated")] = promptBannerRates
                            }),
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 52),
                                Text = "Settings",
                                TextSize = 22,
                                Gradient = Colors.Gradients.Grey,
                                Disabled = scope:Not(bannerStates.HasBanner),
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = promptAutoSellSettings
                            })
                        }
                    })
                },
                Styling = scope:RoundFrame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 0,
                    BackgroundColor3 = Colors.DarkerGray,
                    Image = Images.Patterns.Checkered.Image,
                    ImageTransparency = 0.5,
                    ImageColor3 = Colors.Black,
                    ScaleType = Enum.ScaleType.Tile,
                    TileSize = Images.Patterns.Checkered.TileSize,
                    CornerRadius = Constants.CornerRadius.Menu,
                    CornerPosition = Vector2.new(0, 1)
                })
            }),
            Divider = scope:New "Frame" {
                Size = UDim2.new(0, 3, 1, 0),
                BackgroundTransparency = 0.5,
                BackgroundColor3 = Colors.Black,
                LayoutOrder = 10,
                ZIndex = -10
            },
            Content = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Vertical,
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Units = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,

                        Content = {
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 1,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween,
                                Padding = UDim.new(0, 64),

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = scope:ScrollingGradient({
                                            ColorSequence = bannerStates.Gradient,
                                            Keypoints = 3
                                        }),
                                        Transparency = NumberSequence.new(0, 1),
                                        Rotation = 90
                                    },
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16),
                                        PaddingTop = scope:Lerp(UDim.new(0, 48), UDim.new(0, 18), intro),
                                        PaddingBottom = UDim.new(0, 24)
                                    },
                                    Title = scope:Block({
                                        Size = UDim2.fromOffset(320, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 8),

                                        [Children] = {
                                            scope:AssetIcon({
                                                Size = UDim2.fromOffset(64, 64),
                                                Asset = bannerStates.Currency
                                            }),
                                            Text = scope:Block({
                                                Padding = UDim.new(0, 6),
                                                [Children] = {
                                                    scope:StyledTextLabel({
                                                        Size = UDim2.new(1, 0, 0, 20),
                                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                                            local bannerName = use(bannerStates.Name)
                                                            return `{bannerName} Banner`
                                                        end),
                                                        TextSize = 32,
                                                        TextGradient = scope:ScrollingGradient({
                                                            ColorSequence = bannerStates.Gradient
                                                        }),
                                                        GradientRotation = 0,
                                                        TextXAlignment = Enum.TextXAlignment.Left
                                                    }),
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = bannerStates.Description,
                                                        TextSize = 18,
                                                        TextGradient = bannerStates.Gradient,
                                                        GradientRotation = 0,
                                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                                                        [Children] = scope:StyledTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = bannerStates.Description,
                                                            TextSize = 18,
                                                            StrokeThickness = 0,
                                                            TextTransparency = 0.25,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.Bold
                                                            )
                                                        })
                                                    })
                                                }
                                            })
                                        }
                                    }),
                                    Timer = scope:Block({
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 8),

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            scope:BannerTimer({
                                                BannerID = selectedBanner
                                            })
                                        }
                                    })
                                }
                            }),
                            Footer = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween,
                                Padding = UDim.new(0, 16),

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16),
                                        PaddingTop = UDim.new(0, 16),
                                        PaddingBottom = UDim.new(0, 16)
                                    },
                                    Pity = scope:Block({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        FillDirection = Enum.FillDirection.Vertical,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 8),

                                        [Children] = {
                                            scope:ForPairs(orderedPityKeys, function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                pityKey: string
                                            )
                                                local currentPity = scope:KeyOf(
                                                    Dependencies.PlayerData,
                                                    "BannerData",
                                                    selectedBanner,
                                                    "Pity",
                                                    pityKey
                                                )
                                                local requiredPity = scope:KeyOf(bannerStates.Pity, pityKey)
                                                local intro = scope:Intro(12, nil, (index - 1) * 0.05)

                                                return pityKey,
                                                    scope:Block({
                                                        LayoutOrder = index,

                                                        [Children] = {
                                                            scope:New "UIPadding" {
                                                                PaddingLeft = scope:Lerp(
                                                                    UDim.new(0, 32),
                                                                    UDim.new(),
                                                                    intro
                                                                )
                                                            },
                                                            scope:PityBar({
                                                                Name = pityKey,
                                                                CurrentPity = currentPity,
                                                                RequiredPity = requiredPity,
                                                                Gradient = scope:KeyOf(Colors.Gradients, pityKey)
                                                            })
                                                        }
                                                    })
                                            end)
                                        }
                                    }),
                                    Currency = scope:Block({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        FillDirection = Enum.FillDirection.Vertical,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingRight = scope:Lerp(UDim.new(0, 32), UDim.new(), intro)
                                            },
                                            scope:CurrencyDisplay({
                                                Size = UDim2.fromOffset(240, 48),
                                                Currency = bannerStates.Currency,
                                                TextSize = 24
                                            })
                                        }
                                    })
                                }
                            })
                        },
                        Overlay = scope:DirectionalSpecks({
                            Gradient = scope:Output(Utils.overlay, bannerStates.Gradient),
                            Direction = -Vector2.yAxis,
                            Count = 16
                        }),
                        Styling = {
                            scope:BannerBackground({
                                Image = bannerStates.Background,
                                Gradient = bannerStates.Gradient,
                                ZIndex = -100
                            }),
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1.4, 1),
                                Position = UDim2.fromScale(0.5, 0),
                                AnchorPoint = Vector2.new(0.5, 0),
                                BackgroundTransparency = 1,
                                ClipsDescendants = true,

                                [Children] = {
                                    scope:ForPairs(
                                        scope:StableKeys(bannerStates.Models),
                                        function(use, scope: typeof(scope), rarity: string)
                                            local models = scope:KeyOf(bannerStates.Models, rarity)

                                            return rarity,
                                                scope:ForPairs(models, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    index: number,
                                                    displayParams: Types.BannerModelParams
                                                )
                                                    local bannerItemInfo =
                                                        scope:KeyOf(bannerStates.CurrentPool, rarity, index)
                                                    local name = scope:KeyOf(bannerItemInfo, "Asset")
                                                    local chance = scope:KeyOf(bannerItemInfo, "Chance")
                                                    local isFeatured = scope:KeyOf(bannerItemInfo, "Featured")

                                                    return index,
                                                        scope:BannerAsset({
                                                            Asset = name,
                                                            Chance = chance,
                                                            Featured = isFeatured,
                                                            TextSize = 32,
                                                            DisplayParameters = displayParams
                                                        })
                                                end)
                                        end
                                    )
                                }
                            }
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Footer = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            scope:SummonBuffs({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                BannerStates = bannerStates,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }
                            }),
                            Summon1 = singleButton:set(scope:SummonButton({
                                BannerStates = bannerStates,
                                AmountType = "Single",
                                LayoutOrder = 20
                            })),
                            SummonMax = maxButton:set(scope:SummonButton({
                                BannerStates = bannerStates,
                                AmountType = "Multiple",
                                LayoutOrder = 30
                            }))
                        },
                        Styling = scope:RoundFrame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0,
                            BackgroundColor3 = Colors.Black,
                            CornerRadius = Constants.CornerRadius.Menu,
                            CornerPosition = Vector2.new(1, 1),

                            [Children] = {
                                scope:New "UIGradient" {
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.1, 1),
                                        NumberSequenceKeypoint.new(1, 0)
                                    }),
                                    Rotation = 90
                                }
                            }
                        })
                    })
                }
            })
        }
    }))
end
