local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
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
    ShopBuyAllButton = require(Package.Components.Shop.ShopBuyAllButton),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Prompt = require(Package.Components.Base.Prompt),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    UnitViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    RawModelViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.RawModel),
    Hotbar = require(Package.Components.HUD.BottomHUD.Hotbar),
    Shine = require(Package.Components.Effects.Shine),
    Noise = require(Package.Components.Patterns.Noise),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    LockCamera = require(Package.Components.Camera.LockCamera),
    DisableDepthOfField = require(Package.Components.Camera.DisableDepthOfField),
    CurrencyLabel = require(Package.Components.HUD.BottomHUD.CurrencyLabel),
    RestockTimer = require(Package.Components.Shop.RestockTimer),
    ShopDataProcessor = require(Package.Components.Processors.ShopData),
    GameShopItemProcessor = require(Package.Components.Processors.GameShopItem),
    MenuStyledBlock = require(Package.Components.Gamemodes.Expedition.CheckpointShopMenu.StyledBlock),
    ShopItem = require(Package.Components.Gamemodes.Expedition.CheckpointShopMenu.ShopItem)
}

type Properties = Prompt.Properties & {
    ItemsPerRow: number
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    SinkInput = true,
    HideUI = true,
    ItemsPerRow = 3,
    UniqueID = "CheckpointShop"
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
                    DataKey = "CheckpointShop",
                    ShopKey = "Payload"
                })
                local itemCount = scope:Length(shopStates.Items)
                local rowCount = scope:Computed(function(use)
                    local itemCount = use(itemCount) or 0
                    return math.ceil(itemCount / props.ItemsPerRow)
                end)
                local playerBalance = scope:KeyOf(Dependencies.GamePlayerState, "Yen")

                local maxRefreshes = scope:KeyOf(shopStates.Data, "Shops", shopStates.ShopKey, "MaxRefreshes")
                local refreshesUsed = scope:KeyOf(shopStates.Data, "Refreshes", shopStates.ShopKey)
                local refreshesLeft = scope:Computed(function(use)
                    local maxRefreshes = use(maxRefreshes) or 0
                    local refreshesUsed = use(refreshesUsed) or 0
                    return maxRefreshes - refreshesUsed
                end)
                local hasRefreshes = scope:IsGreaterThan(refreshesLeft, 0)

                -- Meshes
                local shopAssets = scope:ComputedAsync(nil, function(use, scope: typeof(scope), token)
                    local vfxAssets = Actions.GetVFXAsset("Ichiraku")

                    if not token.cancelled then
                        local toUse = vfxAssets:Clone()
                        table.insert(scope, toUse)
                        return toUse
                    end
                end)
                local cartModel = scope:ChildOf(shopAssets, "RamenCart", true)
                local shopModel = scope:ChildOf(shopAssets, "RamenShop", true)

                -- Styling
                local intro = scope:Intro(8)
                local fadeIntro = scope:Intro(3)
                local deviceScale = scope:DeviceScale()

                local gradient = Colors.Gradients.FireGradient
                local shopGradient = Colors.Gradients.GeoBrown
                local primaryColor = gradient.Keypoints[1].Value

                -- Extra
                local isScreenDimDisabled = scope:GetState("ScreenDimDisabled")
                local toggledBillboards = Actions.ToggleBillboards(false)
                local toggleHighlights = Actions.ToggleHighlights(false)

                isScreenDimDisabled:set(true)
                scope:DisableDepthOfField()
                scope:LockCamera(workspace.CurrentCamera.CFrame + Vector3.new(0, 10, 0))

                scope:New "DepthOfFieldEffect" {
                    InFocusRadius = 2.5,
                    Parent = workspace.CurrentCamera,
                    [Tag("Whitelisted")] = true
                }

                table.insert(scope, Actions.ToggleControls(false))
                table.insert(scope, function()
                    isScreenDimDisabled:set(false)
                    Actions.ToggleBillboards(true, toggledBillboards)
                    Actions.ToggleHighlights(true, toggleHighlights)
                end)

                -- Background
                scope:ViewportGui({
                    Distance = 6,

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
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.75,
                            -- Gradient = scope:Output(Utils.overlay, gradient),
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

                -- Functions
                local isOpen = true
                table.insert(scope, function()
                    isOpen = false
                end)

                local function onPurchaseItem(index: number)
                    local success = Actions.ShopPurchaseItem(peek(shopStates.DataKey), peek(shopStates.ShopKey), index)
                    if success == true and isOpen then
                        scope:PlaySound("Buy", 0.1)
                    end
                end
                local function onRefreshShop()
                    Actions.ShopRefresh(peek(shopStates.DataKey), peek(shopStates.ShopKey))
                end

                scope:BindAction("Expedition_CloseCheckpointShop", function()
                    promptScope:doCleanup()
                end)

                return {
                    scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,

                        [Children] = scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 32),

                            Content = {
                                Header = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 64), true),
                                            PaddingRight = scope:InsetPadding("Right", UDim.new(), true),
                                            PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true)
                                        },
                                        scope:MenuHeader({
                                            Text = "Checkpoint Shop",
                                            Gradient = gradient
                                        })
                                    }
                                }),
                                Content = scope:Block({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 32),
                                    LayoutOrder = 10,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
                                        scope:New "UIPadding" {
                                            PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 64), true),
                                            PaddingRight = scope:InsetPadding("Right", UDim.new(0, 64), true)
                                        },
                                        scope:Frame({
                                            Size = UDim2.fromScale(1, 1),

                                            [Children] = {
                                                scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                },
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 280),
                                                    PaddingRight = UDim.new(0, 120)
                                                },
                                                scope:ThemedBlock({
                                                    Size = UDim2.fromScale(1, 1),
                                                    Position = scope:Lerp(
                                                        UDim2.fromScale(0.5, 0.1),
                                                        UDim2.fromScale(0.5, 0),
                                                        intro
                                                    ),
                                                    AnchorPoint = Vector2.new(0.5, 0),
                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                    Theme = "Wood",
                                                    Gradient = shopGradient,
                                                    Padding = UDim.new(0, 16),
                                                    CornerRadius = UDim.new(0, 12),

                                                    Content = {
                                                        scope:New "UIPadding" {
                                                            PaddingLeft = UDim.new(0, 16),
                                                            PaddingRight = UDim.new(0, 16),
                                                            PaddingTop = UDim.new(0, 16),
                                                            PaddingBottom = UDim.new(0, 16)
                                                        },
                                                        scope:StyledVirtualScroller({
                                                            Size = UDim2.fromScale(1, 1),
                                                            ScrollBarImageColor3 = primaryColor,
                                                            ScrollBarImageTransparency = 0.5,
                                                            ItemCount = rowCount,
                                                            ItemHeight = 200,
                                                            ItemPadding = 0,
                                                            StyledBlockConstructor = Components.MenuStyledBlock,
                                                            PaddingLeft = UDim.new(0, 20),
                                                            PaddingRight = UDim.new(0, 20),
                                                            PaddingTop = UDim.new(0, 20),
                                                            PaddingBottom = UDim.new(0, 20),

                                                            RenderItem = function(
                                                                scope: Fusion.Scope,
                                                                index: Fusion.UsedAs<number>
                                                            )
                                                                local scope =
                                                                    innerScope(scope, Fusion, State, Components)

                                                                return scope:StyledBlock({
                                                                    Size = UDim2.new(1, 0, 0, 200),
                                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                                                    HorizontalFlex = Enum.UIFlexAlignment.Fill,

                                                                    Content = {
                                                                        scope:New "UIPadding" {
                                                                            PaddingLeft = UDim.new(0, 64),
                                                                            PaddingRight = UDim.new(0, 64)
                                                                        },
                                                                        scope:ForPairs(
                                                                            table.create(props.ItemsPerRow, true),
                                                                            function(
                                                                                use,
                                                                                scope: typeof(scope),
                                                                                columnIndex: number
                                                                            )
                                                                                local itemIndex = scope:Computed(
                                                                                    function(use)
                                                                                        local index = use(index) or 1
                                                                                        return (index - 1)
                                                                                                * props.ItemsPerRow
                                                                                            + columnIndex
                                                                                    end
                                                                                )
                                                                                local shopItemInfo = scope:KeyOf(
                                                                                    shopStates.Items,
                                                                                    itemIndex
                                                                                )
                                                                                local hasItem =
                                                                                    scope:IsValid(shopItemInfo)

                                                                                return columnIndex,
                                                                                    scope:Computed(function(
                                                                                        use,
                                                                                        scope: typeof(scope)
                                                                                    )
                                                                                        if use(hasItem) then
                                                                                            local itemStates =
                                                                                                scope:GameShopItemProcessor({
                                                                                                    ShopStates = shopStates,
                                                                                                    Info = scope:KeyOf(
                                                                                                        shopStates.Items,
                                                                                                        itemIndex
                                                                                                    ),
                                                                                                    Index = itemIndex
                                                                                                })

                                                                                            return scope:ShopItem({
                                                                                                Size = UDim2.fromOffset(
                                                                                                    200,
                                                                                                    200
                                                                                                ),
                                                                                                ItemStates = itemStates,
                                                                                                Gradient = shopGradient,
                                                                                                LayoutOrder = columnIndex,

                                                                                                [OnEvent("Activated")] = function()
                                                                                                    if
                                                                                                        not peek(
                                                                                                            itemStates.Purchasable
                                                                                                        )
                                                                                                    then
                                                                                                        return
                                                                                                    end
                                                                                                    onPurchaseItem(
                                                                                                        peek(itemIndex)
                                                                                                    )
                                                                                                end
                                                                                            })
                                                                                        end
                                                                                    end)
                                                                            end
                                                                        )
                                                                    },
                                                                    Styling = {
                                                                        scope:Image({
                                                                            Size = UDim2.new(1, 8, 0, 40 + 8),
                                                                            Position = UDim2.new(0, -4, 1, 4),
                                                                            AnchorPoint = Vector2.yAxis,
                                                                            Image = "rbxassetid://89251310640666",
                                                                            ImageColor3 = Colors.Black,
                                                                            ImageTransparency = 0.5,
                                                                            ScaleType = Enum.ScaleType.Stretch
                                                                        }),
                                                                        scope:Image({
                                                                            Size = UDim2.new(1, 0, 0, 40),
                                                                            Position = UDim2.fromScale(0, 1),
                                                                            AnchorPoint = Vector2.yAxis,
                                                                            Image = "rbxassetid://89251310640666",
                                                                            ImageColor3 = Colors.Gray:Lerp(
                                                                                Colors.DarkerGray,
                                                                                0.5
                                                                            ),
                                                                            ImageGradient = shopGradient,
                                                                            ImageTransparency = 0,
                                                                            GradientRotation = 90,
                                                                            ScaleType = Enum.ScaleType.Stretch
                                                                        })
                                                                    }
                                                                })
                                                            end,

                                                            [Children] = scope:New "UIFlexItem" {
                                                                FlexMode = Enum.UIFlexMode.Fill
                                                            }
                                                        }),
                                                        BuyAll = scope:ShopBuyAllButton({
                                                            Size = UDim2.new(1, 0, 0, 52),
                                                            ShopStates = shopStates,
                                                            ItemProcessor = Components.GameShopItemProcessor,
                                                            Gradient = gradient,
                                                            LayoutOrder = 9
                                                        }),
                                                        Refresh = scope:Computed(function(use, scope: typeof(scope))
                                                            if use(hasRefreshes) then
                                                                return scope:PrimaryButton({
                                                                    Size = UDim2.new(1, 0, 0, 64),
                                                                    Text = scope:Output(
                                                                        string.format,
                                                                        "Refresh Shop (%s Left)",
                                                                        refreshesLeft
                                                                    ),
                                                                    TextSize = 24,
                                                                    Gradient = gradient,
                                                                    LayoutOrder = 10,

                                                                    [OnEvent("Activated")] = onRefreshShop
                                                                })
                                                            end
                                                        end)
                                                    },
                                                    [Children] = scope:New "UISizeConstraint" {
                                                        MaxSize = Vector2.new(800, math.huge),
                                                        MinSize = Vector2.new(640, 0)
                                                    }
                                                })
                                            }
                                        }),
                                        scope:Frame({
                                            Size = UDim2.fromOffset(640, 640),
                                            LayoutOrder = 10,

                                            [Children] = scope:UnitViewportDisplay({
                                                Size = UDim2.fromScale(1.025, 1.025),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                Asset = "Ichiraku",
                                                FillColor = Colors.Black,
                                                FillTransparency = scope:Lerp(0, 1, fadeIntro),
                                                OutlineColor = primaryColor,
                                                OutlineTransparency = scope:Lerp(1, 0.25, fadeIntro),
                                                RarityAuraEnabled = false,
                                                Distance = 4.5,
                                                Scale = 0.4,
                                                MaxScale = 0.4,

                                                [Keys.Parallax] = true,

                                                Styling = {
                                                    Cart = scope:RawModelViewportDisplay({
                                                        Size = UDim2.fromScale(1.025, 1.025),
                                                        Position = UDim2.fromScale(0.5, 0.5),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        Model = cartModel,
                                                        Offset = CFrame.new(0, 0.15, 0)
                                                            * CFrame.Angles(0, math.pi / 2, 0),
                                                        Scale = 1.2,
                                                        Distance = 28,

                                                        FillColor = Colors.Black,
                                                        FillTransparency = scope:Lerp(0, 0.5, fadeIntro),
                                                        OutlineColor = Colors.Black,
                                                        OutlineTransparency = scope:Lerp(1, 0, fadeIntro),

                                                        [Keys.Parallax] = true
                                                    })
                                                }
                                            })
                                        })
                                    }
                                }),
                                Footer = scope:ScreenFooter({
                                    ContentAutomaticSize = Enum.AutomaticSize.XY,
                                    HorizontalFlex = Enum.UIFlexAlignment.None,
                                    PaddingLeft = UDim.new(0, 48),
                                    PaddingRight = UDim.new(0, 48),
                                    Padding = UDim.new(0, 32),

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
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
                                        Hotbar = scope:StyledScrollingFrame({
                                            Size = UDim2.new(1, 0, 0, 108 + 32),
                                            AutomaticCanvasSize = Enum.AutomaticSize.X,
                                            Theme = "Outlined",
                                            Gradient = shopGradient,
                                            ScrollBarImageColor3 = primaryColor,
                                            ScrollingDirection = Enum.ScrollingDirection.X,
                                            StyledBlockConstructor = Components.ThemedBlock,
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16),
                                            PaddingTop = UDim.new(0, 16),
                                            PaddingBottom = UDim.new(0, 16),
                                            LayoutOrder = 10,

                                            Content = {
                                                scope:Hotbar({
                                                    BindActions = false
                                                })
                                            }
                                        })
                                    },
                                    RightContent = {
                                        scope:CurrencyLabel({
                                            Size = UDim2.fromOffset(240, 48),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            Currency = "Yen",
                                            Amount = playerBalance,
                                            IconSize = UDim2.fromOffset(64, 64),
                                            TextSize = 36
                                        })
                                    },
                                    Styling = {
                                        Gradient = scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 1),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            Theme = "Wood",
                                            BackgroundColor3 = Colors.Gray,
                                            ZIndex = 10
                                        })
                                    }
                                })
                            },
                            Styling = {
                                scope:Frame({
                                    Size = UDim2.fromOffset(640, 640),
                                    Position = UDim2.fromScale(0.1, 0.5),
                                    AnchorPoint = Vector2.new(0, 0.5),

                                    [Children] = {
                                        Shop = scope:RawModelViewportDisplay({
                                            Size = UDim2.fromScale(1.025, 1.025),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Model = shopModel,
                                            Offset = CFrame.new(0, 0.15, 0) * CFrame.Angles(0, math.pi / 2, 0),
                                            Scale = 0.2,
                                            Distance = 7,

                                            FillColor = Colors.Black,
                                            FillTransparency = scope:Lerp(0, 0.5, fadeIntro),
                                            OutlineColor = Colors.Black,
                                            OutlineTransparency = scope:Lerp(1, 0, fadeIntro),

                                            [Keys.Parallax] = true
                                        })
                                    }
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
