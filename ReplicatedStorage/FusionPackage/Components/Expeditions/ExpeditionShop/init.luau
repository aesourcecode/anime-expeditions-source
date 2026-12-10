local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Tag = Fusion.Tag
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    AllShopsButton = require(Package.Components.Shop.AllShopsButton),
    ShopBuyAllButton = require(Package.Components.Shop.ShopBuyAllButton),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    Prompt = require(Package.Components.Base.Prompt),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    UnitViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    ShopItem = require(Package.Components.Shop.ShopItem),
    RestockTimer = require(Package.Components.Shop.RestockTimer),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    Shine = require(Package.Components.Effects.Shine),
    Noise = require(Package.Components.Patterns.Noise),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    LockCamera = require(Package.Components.Camera.LockCamera),
    DisableDepthOfField = require(Package.Components.Camera.DisableDepthOfField),
    ShopDataProcessor = require(Package.Components.Processors.ShopData),
    ShopItemProcessor = require(Package.Components.Processors.ShopItem)
}

type Properties = Prompt.Properties & {
    OnClose: () -> ()
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    SinkInput = true,
    HideUI = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    return promptScope:Prompt(Utils.merge(
        props,
        {
            Constructor = function(scope: Fusion.Scope)
                local scope = scope:innerScope(Fusion, State, Components)

                -- States
                local shopStates = scope:ShopDataProcessor({
                    DataKey = "ExpeditionShop"
                })

                -- Styling
                local intro = scope:Intro(8)
                local fadeIntro = scope:Intro(3)
                local deviceScale = scope:DeviceScale(nil, 1.1)
                local gradient = Colors.Gradients.ExpeditionShop
                local primaryColor = gradient.Keypoints[1].Value

                -- Extra
                local isScreenDimDisabled = scope:GetState("ScreenDimDisabled")
                local toggledBillboards = Actions.ToggleBillboards(false)

                isScreenDimDisabled:set(true)
                scope:DisableDepthOfField()
                scope:LockCamera()

                scope:New "DepthOfFieldEffect" {
                    InFocusRadius = 2.5,
                    Parent = workspace.CurrentCamera,
                    [Tag("Whitelisted")] = true
                }

                table.insert(scope, Actions.ToggleControls(false))
                table.insert(scope, function()
                    isScreenDimDisabled:set(false)
                    Actions.ToggleBillboards(true, toggledBillboards)
                end)

                -- Background
                scope:ViewportGui({
                    Distance = 3,

                    [Children] = {
                        Dim = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.DarkerGray,
                            BackgroundTransparency = 0.25
                        },
                        Gradient = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.25,
                            ZIndex = 10,

                            [Children] = {
                                scope:New "UIGradient" {
                                    -- Transparency = NumberSequence.new(0, 1),
                                    Color = gradient,
                                    Rotation = 90
                                }
                            }
                        },
                        scope:ScreenRays({
                            Size = UDim2.fromScale(1.05, 1.05),
                            Intro = intro,
                            -- BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.75,
                            Gradient = scope:Output(Utils.overlay, gradient),
                            ZIndex = 15,

                            [Keys.Parallax] = true
                        }),
                        scope:Noise({
                            Size = UDim2.fromScale(1, 1),
                            ImageTransparency = 0.9,
                            ZIndex = 20
                        }),
                        scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.25,
                            BackgroundColor3 = Colors.Black,
                            ZIndex = 25,

                            [Children] = {
                                scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            }
                        }
                    }
                })

                return {
                    scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,

                        [Children] = scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,

                            Content = {
                                Content = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Padding = UDim.new(0, 32),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 64), true),
                                            PaddingRight = scope:InsetPadding("Right", UDim.new(0, 64), true),
                                            PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true),
                                            PaddingBottom = UDim.new(0, 32)
                                        },
                                        Header = scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,

                                            [Children] = {
                                                scope:MenuHeader({
                                                    Text = "Expedition Shop",
                                                    Gradient = gradient
                                                })
                                            }
                                        }),
                                        Content = scope:Block({
                                            Size = UDim2.fromScale(1, 1),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                            Padding = UDim.new(0, 8),
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                },
                                                Shop = scope:BlackBlock({
                                                    Size = UDim2.new(0, 900, 1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                    Position = scope:Lerp(
                                                        UDim2.fromScale(1, 0.625),
                                                        UDim2.fromScale(1, 0.525),
                                                        intro
                                                    ),
                                                    AnchorPoint = Vector2.new(1, 0.5),
                                                    BackgroundTransparency = 0.15,
                                                    CornerRadius = UDim.new(0, 12),

                                                    Content = {
                                                        RestockTimer = scope:Computed(function(
                                                            use,
                                                            scope: typeof(scope)
                                                        )
                                                            if use(shopStates.Restocks) then
                                                                return scope:RoundFrame({
                                                                    Size = UDim2.new(1, 0, 0, 56),
                                                                    BackgroundColor3 = Colors.DarkerGray,
                                                                    CornerRadius = UDim.new(0, 12),
                                                                    CornerPosition = Vector2.new(0.5, 0),

                                                                    DirectChildren = {
                                                                        scope:RestockTimer({
                                                                            Size = UDim2.new(1, -32, 0, 16),
                                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                                            Gradient = gradient,
                                                                            RestockTime = shopStates.RestockTime
                                                                        }),
                                                                        scope:New "Frame" {
                                                                            Size = UDim2.new(1, 0, 0, 2),
                                                                            Position = UDim2.fromScale(0, 1),
                                                                            AnchorPoint = Vector2.yAxis,
                                                                            BackgroundColor3 = Colors.Black
                                                                        }
                                                                    }
                                                                })
                                                            end
                                                        end),
                                                        Items = scope:StyledScrollingFrame({
                                                            Size = UDim2.fromScale(1, 1),
                                                            AutomaticCanvasSize = Enum.AutomaticSize.Y,
                                                            ScrollBarImageColor3 = primaryColor,
                                                            ScrollingDirection = Enum.ScrollingDirection.Y,
                                                            FillDirection = Enum.FillDirection.Horizontal,
                                                            UIScale = deviceScale,
                                                            PaddingTop = UDim.new(0, 16),
                                                            PaddingBottom = UDim.new(0, 16),
                                                            PaddingLeft = UDim.new(0, 16),
                                                            PaddingRight = UDim.new(0, 16),
                                                            Padding = UDim.new(0, 16),
                                                            Wraps = true,
                                                            LayoutOrder = 10,

                                                            Content = scope:ForPairs(shopStates.ItemSet, function(
                                                                use,
                                                                scope: typeof(scope),
                                                                index: number
                                                            )
                                                                local itemStates = scope:ShopItemProcessor({
                                                                    ShopStates = shopStates,
                                                                    Info = scope:KeyOf(shopStates.Items, index)
                                                                })

                                                                return index,
                                                                    scope:ShopItem({
                                                                        Size = UDim2.new(0.333, -12, 0, 300),
                                                                        ItemStates = itemStates,
                                                                        LayoutOrder = index,

                                                                        OnPurchase = function(amount: number)
                                                                            Actions.ExpeditionShopPurchaseItem(
                                                                                "Shop",
                                                                                peek(index),
                                                                                amount
                                                                            )
                                                                        end
                                                                    })
                                                            end),
                                                            [Children] = scope:New "UIFlexItem" {
                                                                FlexMode = Enum.UIFlexMode.Fill
                                                            }
                                                        })
                                                    }
                                                })
                                            }
                                        })
                                    },
                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                Footer = scope:ScreenFooter({
                                    Actions = {
                                        Back = {
                                            Text = "Back",
                                            Gradient = Colors.Gradients.Grey,
                                            ContentType = "LeftContent",

                                            [OnEvent("Activated")] = function()
                                                promptScope:doCleanup()
                                            end
                                        }
                                    },
                                    Content = {
                                        scope:AllShopsButton({
                                            Size = UDim2.fromOffset(180, 52),
                                            LayoutOrder = 20,
                                            OnOpen = function()
                                                promptScope:doCleanup()
                                                Actions.ToggleMenu("Shops", true)
                                            end
                                        }),
                                        scope:ShopBuyAllButton({
                                            Size = UDim2.fromOffset(180, 52),
                                            ShopStates = shopStates,
                                            Gradient = gradient,
                                            LayoutOrder = 10
                                        }),
                                        scope:ForPairs(shopStates.Currencies, function(
                                            use,
                                            scope: typeof(scope),
                                            index: number,
                                            currency: string
                                        )
                                            return index,
                                                scope:CurrencyDisplay({
                                                    Currency = currency,
                                                    BackgroundColor3 = Colors.DarkerGray
                                                })
                                        end)
                                    }
                                })
                            },
                            Styling = {
                                scope:Frame({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.1, 0.5),
                                    AnchorPoint = Vector2.new(0, 0.5),

                                    [Children] = scope:UnitViewportDisplay({
                                        Size = UDim2.fromScale(1.025, 1.025),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Asset = "Sabo",
                                        FillColor = Colors.Black,
                                        FillTransparency = scope:Lerp(0, 1, fadeIntro),
                                        OutlineColor = primaryColor,
                                        OutlineTransparency = scope:Lerp(1, 0.25, fadeIntro),
                                        RarityAuraEnabled = false,
                                        Scale = 0.15,
                                        MaxScale = 0.15,
                                        Distance = 5,

                                        [Keys.Parallax] = true
                                    })
                                }),
                                scope:Shine({
                                    Size = UDim2.fromScale(2.5, 2.5),
                                    Position = UDim2.fromScale(1, 0),
                                    AnchorPoint = Vector2.new(0.45, 0.55),
                                    Transparency = 0.5,
                                    Gradient = scope:Output(Utils.overlay, gradient),
                                    ZIndex = 20,

                                    [Children] = scope:New "UIAspectRatioConstraint" {}
                                })
                            },
                            Overlay = {
                                Dim = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.Black,
                                    BackgroundTransparency = intro
                                }
                            },
                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill,
                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                },
                                scope:New "UIScale" {
                                    Scale = deviceScale
                                }
                            }
                        })
                    })
                }
            end
        } :: Prompt.Properties
    ))
end
