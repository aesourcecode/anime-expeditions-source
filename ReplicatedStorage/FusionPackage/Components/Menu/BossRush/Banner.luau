local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    UnitViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    MilestoneRewards = require(Package.Components.Base.ScrollingFrame.MilestoneRewards),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    UIParticles = require(Package.Components.UIParticles.UIParticles),
    Checkered = require(Package.Components.Patterns.Checkered),
    LockCamera = require(Package.Components.Camera.LockCamera),
    BannerProcessor = require(Package.Components.Processors.Banner),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    BannerMilestonesPrompt = require(Package.Components.Prompts.BannerMilestonesPrompt),
    MapButton = require(Package.Components.Menu.Expedition.MapButton),
    AutoSellSettings = require(Package.Components.Menu.Summon.AutoSellSettings),
    ProductButton = require(Package.Components.Menu.Summon.ProductButton),
    SummonButton = require(Package.Components.Menu.Summon.SummonButton),
    BannerRates = require(Package.Components.Menu.Summon.BannerRates),
    PityBar = require(Package.Components.Menu.Summon.PityBar)
}

type Properties = StyledBlock.Properties & {
    MenuStates: {
        SelectedPage: Fusion.UsedAs<string>,
        SelectedMap: Fusion.UsedAs<string>
    },
    MapStates: QueueDataProcessor.State,

    OnSelect: (Types.QueueData) -> (),
    OnMatchmake: (Types.QueueData) -> (),
    OnClose: () -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    CornerRadius = UDim.new(0, 8)
}

local camera = workspace.CurrentCamera

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local mapStates = props.MapStates

    -- Banner
    local bannerStates = scope:BannerProcessor({
        Banner = scope:Output(string.format, "%sBanner", mapStates.MapName)
    })
    local featuredAsset = scope:KeyOf(bannerStates.CurrentPool, "Secret", 1, "Asset")
    local featuredAssetStates = scope:AssetInfoProcessor(featuredAsset)

    -- Milestones
    local milestoneIndex =
        scope:TKeyOf(Dependencies.PlayerData, { "BannerData", bannerStates.Banner, "MilestoneIndex" }, 1)
    local claimedMilestones =
        scope:TKeyOf(Dependencies.PlayerData, { "BannerData", bannerStates.Banner, "ClaimedMilestones" }, 0)
    local milestoneProgress =
        scope:TKeyOf(Dependencies.PlayerData, { "BannerData", bannerStates.Banner, "SummonCount" }, 0)

    local milestoneList = scope:TKeyOf(bannerStates.Info, { "SummonMilestones" })
    local milestoneRewards = scope:TKeyOf(milestoneList, { milestoneIndex })
    local hasMilestones = scope:IsFilled(milestoneRewards)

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

    -- Styling
    local intro = scope:Intro(6)
    local transitionIntro = scope:Intro(6)
    local _deviceScale = scope:DeviceScale()
    local gradient = bannerStates.Gradient
    local brightGradient = scope:Output(Utils.overlay, gradient)
    local primaryColor = scope:TKeyOf(gradient, { "Keypoints", 1, "Value" })

    scope:Observer(menuStates.SelectedMap):onChange(function()
        transitionIntro:setPosition(0)
    end)

    -- Functions
    local function selectPage(page: string)
        menuStates.SelectedPage:set(page)
    end
    local function promptBannerRates()
        scope:BannerRates({
            BannerStates = bannerStates
        })
    end
    local function promptAutoSellSettings()
        scope:AutoSellSettings({
            BannerName = bannerStates.Name,
            Gradient = bannerStates.Gradient,
            Rates = bannerStates.Rates,
            Settings = scope:KeyOf(Dependencies.PlayerData, "Settings", "AutoSell", bannerStates.Banner),

            OnChange = function(rarity: string, isShiny: boolean, newValue: boolean)
                Actions.ToggleAutoSell(peek(bannerStates.Banner), rarity, isShiny, newValue)
            end
        })
    end
    local function purchaseProduct(product: string)
        Actions.StorePurchaseProduct(product)
    end
    local function claimAllMilestones()
        Actions.FireNode("BANNER_CLAIM_MILESTONES", "FireServer", peek(bannerStates.Banner))
    end
    local function viewAllMilestones()
        scope:BannerMilestonesPrompt({
            BannerStates = bannerStates,
            Milestones = milestoneList,
            Gradient = gradient
        })
    end

    -- Background
    scope:LockCamera(camera.CFrame.Position + Vector3.new(0, 500, 0))
    scope:ViewportGui({
        Transparency = 0,
        LightInfluence = 0,
        Distance = 5,
        ZOffset = -10,

        [Children] = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black
            },
            Background = scope:New "ImageLabel" {
                Size = UDim2.new(1, 48, 1, 48),
                BackgroundTransparency = 1,
                Image = scope:Fallback(bannerStates.Background, ""),
                ImageTransparency = 0.75,
                ScaleType = Enum.ScaleType.Crop,

                -- [Keys.Parallax] = true,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(0, 0.5),
                    Rotation = 90
                }
            },
            Gradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.5,
                ZIndex = 11,

                [Children] = scope:New "UIGradient" {
                    Color = brightGradient,
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = -90
                }
            },
            BlackGradient = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0,
                BackgroundColor3 = Colors.Black,
                ZIndex = 10,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(1, 0),
                    Rotation = 90
                }
            },
            -- scope:ScreenRays { Size = UDim2.fromScale(1.1, 1.1), Gradient =
            -- brightGradient, BackgroundTransparency = 0.75,

            --  [Keys.Parallax] = true, },
            scope:Checkered({
                Size = UDim2.fromScale(1, 1),
                ImageTransparency = 0.9,
                ZIndex = 20
            }),
            Vignette = scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = Images.VignetteOverlay,
                ImageColor3 = Colors.Black,
                ZIndex = 20
            },

            scope:UIParticles({
                Size = UDim2.fromScale(1.2, 1.2),
                Position = UDim2.fromScale(0.4, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Preset = "BossRushBannerButton",
                Gradient = gradient,
                ZIndex = 50
            })
        }
    })

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            Content = scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 32),
                LayoutOrder = 10,

                Content = {
                    Header = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 16),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 32), true),
                                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), true),
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true)
                            },
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 32),
                                        PaddingRight = UDim.new(0, 32)
                                    },
                                    BannerType = scope:FlowLabel({
                                        Size = UDim2.new(),
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = bannerStates.Name,
                                        Icon = Images.Icons_26px.Sparkle,
                                        TextSize = 28,
                                        TextColor3 = Colors.Black,
                                        StrokeColor = Colors.White,
                                        TextGradient = gradient,
                                        StrokeGradient = gradient,
                                        GradientRotation = 90,
                                        StrokeGradientRotation = 90,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    }),
                                    FeaturedUnit = scope:ShadowTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = featuredAssetStates.DisplayName,
                                        TextSize = 64,
                                        TextGradient = brightGradient,
                                        TextXAlignment = Enum.TextXAlignment.Right,
                                        LayoutOrder = 10,

                                        [Children] = scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 32)
                                        }
                                    })
                                }
                            }),
                            scope:ThemedBlock({
                                Size = UDim2.fromOffset(480, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Theme = "BossRush",
                                Gradient = gradient,
                                LayoutOrder = 50,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 8),
                                        PaddingLeft = UDim.new(0, 32),
                                        PaddingRight = UDim.new(0, 32)
                                    },
                                    scope:SplitTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Output(
                                            string.format,
                                            bannerStates.Description,
                                            featuredAssetStates.Asset
                                        ),
                                        TextSize = 20,
                                        TextTransparency = 0.2,
                                        GradientRotation = 90,
                                        TextXAlignment = Enum.TextXAlignment.Right,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextWrapped = true,
                                        Processors = TextProcessors.Quest
                                    })
                                }
                            }),
                            Pity = scope:Block({
                                FillDirection = Enum.FillDirection.Vertical,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 100,

                                [Children] = {
                                    scope:ForPairs(
                                        orderedPityKeys,
                                        function(use, scope: typeof(scope), index: number, pityKey: string)
                                            local currentPity = scope:KeyOf(
                                                Dependencies.PlayerData,
                                                "BannerData",
                                                bannerStates.Banner,
                                                "Pity",
                                                pityKey
                                            )
                                            local requiredPity = scope:KeyOf(bannerStates.Pity, pityKey)

                                            return pityKey,
                                                scope:Block({
                                                    LayoutOrder = index,

                                                    [Children] = {
                                                        scope:New "UIPadding" {
                                                            PaddingRight = scope:Lerp(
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
                                        end
                                    )
                                }
                            })
                            -- scope:AssetIcon { Size = UDim2.fromOffset(120, 120), Asset =
                            -- bannerStates.Currency, HasTooltip = true, LayoutOrder =
                            -- 100,

                            --  [Keys.TooltipPosition] = Vector2.new(0, 0.5),

                            --  [Children] = { scope:UIParticles { Size =
                            --  UDim2.fromScale(1.5, 1.5), Position = UDim2.fromScale(0.5,
                            --  0.5), AnchorPoint = Vector2.new(0.5, 0.5), Preset =
                            --  "BossRushBannerButton", Gradient = gradient, ZIndex =
                            --  -100, }, } },
                        }
                    }),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        Padding = UDim.new(0, 32),
                        LayoutOrder = 50,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 32), true),
                                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), true)
                            },
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                Padding = UDim.new(0, 32),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:ThemedBlock({
                                        Size = UDim2.new(0, 280, 0, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Theme = "Black",

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 16),
                                                PaddingBottom = UDim.new(0, 16),
                                                PaddingLeft = UDim.new(0, 16),
                                                PaddingRight = UDim.new(0, 16)
                                            },
                                            scope:ForPairs({ "ShinyHunterGamepass" }, function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                product: string
                                            )
                                                return index,
                                                    scope:ProductButton({
                                                        Size = UDim2.new(1, 0, 0, 128),
                                                        Asset = product,
                                                        LayoutOrder = 100 + index,

                                                        [OnEvent("Activated")] = function()
                                                            purchaseProduct(product)
                                                        end
                                                    })
                                            end)
                                        }
                                    })
                                }
                            }),
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                Padding = UDim.new(0, 32),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    Currency = scope:Block({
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
                                    }),
                                    Milestones = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasMilestones) then
                                            return
                                        end

                                        return scope:ThemedBlock({
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 16),
                                            Theme = "BossRush",
                                            Gradient = gradient,

                                            Content = {
                                                scope:MilestoneRewards({
                                                    Size = UDim2.fromOffset(640, 0),
                                                    Value = milestoneProgress,
                                                    Rewards = milestoneRewards,
                                                    ClaimedRewards = claimedMilestones,
                                                    SlotSize = 64,
                                                    ItemWidth = 360,
                                                    Gradient = gradient,

                                                    OnClaim = claimAllMilestones
                                                })
                                                -- scope:PrimaryButton { Size =
                                                -- UDim2.fromOffset(80, 80), Icon =
                                                -- Images.Icons_26px.DownArrow, Gradient =
                                                -- gradient, LayoutOrder = 10,

                                                --  [OnEvent "Activated"] =
                                                --  viewAllMilestones, },
                                            }
                                        })
                                    end)
                                }
                            })
                        }
                    }),
                    Actions = scope:ScreenFooter({
                        GradientTransparency = NumberSequence.new(0.75, 0),

                        Actions = {
                            Back = {
                                Text = "Back",
                                Gradient = Colors.Gradients.Grey,
                                ContentType = "LeftContent",

                                [OnEvent("Activated")] = function()
                                    selectPage("Entry")
                                end
                            },
                            Rates = {
                                Text = "Rates",
                                Gradient = Colors.Gradients.Grey,
                                ContentType = "RightContent",

                                [OnEvent("Activated")] = promptBannerRates
                            }
                            -- Settings = { Text = "Settings", Gradient =
                            -- Colors.Gradients.Grey, ContentType = "RightContent",

                            --  [OnEvent "Activated"] = promptAutoSellSettings, },
                        },
                        Content = {
                            Summon1 = scope:SummonButton({
                                Size = UDim2.fromOffset(300, 72),
                                BuyText = "Exchange",
                                BannerStates = bannerStates,
                                AmountType = "Single",
                                LayoutOrder = 10
                            }),
                            SummonMax = scope:SummonButton({
                                Size = UDim2.fromOffset(300, 72),
                                BuyText = "Exchange",
                                BannerStates = bannerStates,
                                AmountType = "Multiple",
                                LayoutOrder = 20
                            })
                        }
                    })
                },
                Styling = {
                    -- scope:BossPreview { MapStates = mapStates, },
                    FeaturedUnit = scope:UnitViewportModel({
                        Size = UDim2.fromOffset(320, 320),
                        Position = UDim2.fromScale(0.4, 0.55),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Asset = featuredAsset,
                        Offset = scope:Computed(function(use, scope: typeof(scope))
                            local transitionIntro = use(transitionIntro)
                            return CFrame.new(0, math.lerp(-0.1, 0, transitionIntro), 0)
                        end),
                        OutlineColor = primaryColor,
                        OutlineTransparency = 0,
                        FillColor = Colors.Black,
                        FillTransparency = 1,
                        Distance = scope:Lerp(5, 4, transitionIntro),
                        Scale = 0.125,
                        RarityAuraEnabled = false
                    }),
                    scope:UIParticles({
                        Preset = "BossRushBanner",
                        Gradient = gradient
                    })
                },
                Overlay = {
                    Transition = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = transitionIntro,
                        ZIndex = 100
                    }
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
