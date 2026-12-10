-- Blind recreation test (Claude, 2026-10-28). Built from the data side only, without
-- reading Menu.Summon's layout.
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
const Dependencies: { read PlayerData: Fusion.StateObject<unknown> } = require(Package.Dependencies)
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

type Rarity = "Secret" | "Mythic" | "Legendary" | "Epic" | "Rare"
type PityRarity = "Mythic" | "Legendary"
const RATE_ORDER: { Rarity } = { "Secret", "Mythic", "Legendary", "Epic", "Rare" }
const PITY_ORDER: { PityRarity } = { "Mythic", "Legendary" }
const SUMMON_AMOUNTS = { 1, 10 }

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    Image = require(Package.Components.Base.Image),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    BannerModel = require(Package.Components.Base.ModelDisplay.Banner),
    Bar = require(Package.Components.Base.Bar),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ThemedDivider = require(Package.Components.Decals.ThemedDivider),
    Checkered = require(Package.Components.Patterns.Checkered),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    BannerProcessor = require(Package.Components.Processors.Banner)
}

type Properties = Block.Properties & {
    Banners: Fusion.UsedAs<{ string }?>,
    SelectedBanner: Fusion.UsedAs<string?>,
    OnClose: (() -> ())?
}
const BannerStyles = require("@game/ReplicatedStorage/Shared/Information/BannerInfo/BannerStyling")
type BannerStyling = BannerStyles.Styling
type PoolEntry = { Asset: string, Featured: boolean? }
type ModelEntry = { Asset: string, Featured: boolean?, Info: BannerStyles.Model }
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None
}

return function(outerScope: Fusion.Scope, inputProps: Properties)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const props: Properties = Utils.merge(DefaultProperties, inputProps)

    -- States
    const bannerStyling: { [string]: BannerStyling } = BannerStyles
    const banners: Fusion.Computed<{ string }> = scope:Computed(function(use): { string }
        local banners = use(props.Banners)
        if banners and #banners > 0 then
            return banners
        end

        local output = {}
        for bannerId, styling in bannerStyling do
            if styling.Models then
                table.insert(output, bannerId)
            end
        end
        table.sort(output, function(a, b)
            local stylingA = bannerStyling[a]
            local stylingB = bannerStyling[b]
            return (stylingA.LayoutOrder or 100) < (stylingB.LayoutOrder or 100)
        end)
        return output
    end)
    const selectedBanner: Fusion.Value<string?> = scope:Value(peek(props.SelectedBanner) or peek(banners)[1])
    local bannerStates = scope:BannerProcessor({
        Banner = selectedBanner
    })
    local rawRates = scope:KeyOf(bannerStates.Info, "Rates")
    local playerPity = scope:TKeyOf(Dependencies.PlayerData, { "BannerData", selectedBanner, "Pity" })
    local refreshText = scope:Computed(function(use)
        local refreshTime = use(bannerStates.RefreshTime)
        if not refreshTime then
            return "Limited Banner"
        end
        return `Refreshes in {Utils.formatTimeHMS(refreshTime - os.time() % refreshTime)}`
    end)

    const models: Fusion.Computed<{ ModelEntry }> = scope:Computed(function(use): { ModelEntry }
        const currentPool: { [string]: { [number]: PoolEntry } } = use(bannerStates.CurrentPool) or {}
        const modelInfo: { [string]: { [number]: BannerStyles.Model } } = use(bannerStates.Models) or {}
        const output: { ModelEntry } = {}

        for rarity, rarityModels in modelInfo do
            const rarityPool: { [number]: PoolEntry } = currentPool[rarity] or {}
            for index, info in rarityModels do
                local entry = rarityPool[index]
                if not entry then
                    continue
                end
                table.insert(output, {
                    Asset = entry.Asset,
                    Featured = entry.Featured,
                    Info = info
                })
            end
        end
        table.sort(output, function(a: ModelEntry, b: ModelEntry)
            return (a.Info.Index or 0) < (b.Info.Index or 0)
        end)
        return output
    end)

    -- Styling
    local gradient = scope:Fallback(bannerStates.Gradient, Colors.Gradients.Summon)
    local transitionIntro = scope:Intro(6)
    local deviceScale = scope:DeviceScale()

    scope:Observer(selectedBanner):onChange(function()
        transitionIntro:setPosition(0)
    end)

    local function panelHeader(text: string, icon: string, layoutOrder: number)
        return scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),
            LayoutOrder = layoutOrder,

            [Children] = {
                scope:Icon_26px({
                    Icon = icon,
                    ImageGradient = gradient
                }),
                scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = text,
                    TextSize = 24,
                    LayoutOrder = 10
                })
            }
        })
    end

    -- Explicit Child boundaries avoid recursive-indexer failures for valid child tables.
    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,

                Content = {
                    Left = scope:ThemedBlock({
                        Size = UDim2.new(0, 440, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Theme = "Color",
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0,
                        CornerRadius = UDim.new(),
                        Padding = UDim.new(0, 16),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true),
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 16), true),
                                PaddingBottom = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            Header = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 1,

                                [Children] = scope:MenuHeader({
                                    Text = "Summon",
                                    Icon = Images.MenuIcons.Summon,
                                    Gradient = Colors.Gradients.Summon
                                })
                            },
                            Banners = scope:StyledScrollingFrame({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = UDim.new(0, 16),
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16),
                                Padding = UDim.new(0, 16),
                                LayoutOrder = 20,

                                StyledBlockConstructor = Components.DarkGrayBlock,

                                Content = {
                                    scope:ForPairs(
                                        banners,
                                        function(use, scope: typeof(scope), index: number, bannerId: string)
                                            const isSelected: Fusion.Computed<boolean> =
                                                scope:IsEqual(selectedBanner, bannerId)
                                            local styling: BannerStyling = bannerStyling[bannerId] or {}

                                            return index,
                                                scope:PrimaryButton({
                                                    Size = UDim2.new(1, 0, 0, 80),
                                                    Text = `{styling.Name or bannerId} Banner`,
                                                    TextSize = 26,
                                                    Gradient = scope:Computed(function(use): ColorSequence
                                                        return if use(isSelected)
                                                            then styling.Gradient or Colors.Gradients.Summon
                                                            else Colors.Gradients.DarkGrey
                                                    end),
                                                    Outlined = isSelected,
                                                    Selected = isSelected,
                                                    LayoutOrder = index,

                                                    [OnEvent("Activated")] = function()
                                                        selectedBanner:set(bannerId)
                                                    end
                                                })
                                        end
                                    )
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Close = scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 80),
                                Text = "Close",
                                TextSize = 26,
                                Gradient = Colors.Gradients.Grey,
                                LayoutOrder = 100,

                                [OnEvent("Activated")] = props.OnClose or function()
                                    Actions.ToggleMenu("Summon", false)
                                end
                            })
                        } :: Fusion.Child
                    }),
                    Right = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 24),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 32), false)
                            },
                            Header = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 16),
                                ZIndex = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 32),
                                        PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), false),
                                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 24), false)
                                    },
                                    Chip = scope:ThemedBlock({
                                        Theme = "Black",

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8),
                                                PaddingRight = UDim.new(0, 8),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            scope:Icon_26px({
                                                Size = UDim2.fromOffset(52, 52),
                                                Icon = Images.Icons_26px.Sparkles,
                                                ImageGradient = gradient
                                            })
                                        } :: Fusion.Child
                                    }),
                                    Titles = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 4),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            Eyebrow = scope:ThemedBlock({
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Theme = "Black",
                                                Padding = UDim.new(0, 6),

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 2),
                                                        PaddingBottom = UDim.new(0, 2),
                                                        PaddingLeft = UDim.new(0, 8),
                                                        PaddingRight = UDim.new(0, 8)
                                                    },
                                                    scope:Icon_26px({
                                                        Icon = Images.Icons_26px.Clock,
                                                        ImageGradient = gradient
                                                    }),
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = refreshText,
                                                        TextSize = 18,
                                                        TextGradient = gradient,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),
                                                        LayoutOrder = 10
                                                    })
                                                } :: Fusion.Child
                                            }),
                                            Title = scope:ShadowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Output(string.format, "%s Banner", bannerStates.Name),
                                                TextSize = 40,
                                                TextGradient = scope:Output(
                                                    Utils.overlayGradient,
                                                    gradient,
                                                    Colors.White,
                                                    0.5
                                                ),
                                                LayoutOrder = 10
                                            })
                                        }
                                    })
                                } :: Fusion.Child
                            }),
                            scope:ThemedDivider({
                                Theme = "Dotted",
                                LayoutOrder = 10
                            }),
                            Page = scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 24),
                                LayoutOrder = 20,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 32),
                                        PaddingRight = scope:InsetPadding("Right", UDim.new(0, 32), false)
                                    },
                                    Showcase = scope:Block({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Padding = UDim.new(0, 16),

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            Banner = scope:StyledBlock({
                                                Size = UDim2.fromScale(1, 1),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                                CornerRadius = Constants.CornerRadius.Menu,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 16),
                                                        PaddingBottom = UDim.new(0, 72),
                                                        PaddingLeft = UDim.new(0, 16),
                                                        PaddingRight = UDim.new(0, 16)
                                                    },
                                                    scope:ForPairs(models, function(
                                                        use,
                                                        scope: typeof(scope),
                                                        index: number,
                                                        entry: ModelEntry
                                                    )
                                                        local info = entry.Info

                                                        return index,
                                                            scope:BannerModel({
                                                                Size = UDim2.fromScale(1, 1),
                                                                Name = entry.Asset,
                                                                SubLabel = if entry.Featured then "Featured" else nil,
                                                                Gradient = gradient,
                                                                Hidden = info.Hidden,
                                                                CameraDistance = info.CameraDistance,
                                                                CameraRotation = info.CameraRotation,
                                                                CameraOffset = info.CameraOffset,
                                                                LabelPosition = info.LabelPosition
                                                                    or UDim2.fromScale(0.5, 0.92),
                                                                TextSize = if info.ZIndex == 2 then 28 else 24,
                                                                ZIndex = info.ZIndex or 1,
                                                                LayoutOrder = index
                                                            })
                                                    end)
                                                } :: Fusion.Child,
                                                Styling = {
                                                    Background = scope:Image({
                                                        Size = UDim2.fromScale(1, 1),
                                                        Image = bannerStates.Background,
                                                        ScaleType = Enum.ScaleType.Crop,
                                                        ZIndex = -90,

                                                        [Children] = scope:New "UICorner" {
                                                            CornerRadius = Constants.CornerRadius.Menu
                                                        }
                                                    }),
                                                    Fade = scope:New "Frame" {
                                                        Size = UDim2.fromScale(1, 1),
                                                        BackgroundColor3 = Colors.Black,
                                                        ZIndex = -80,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = Constants.CornerRadius.Menu
                                                            },
                                                            scope:New "UIGradient" {
                                                                Transparency = NumberSequence.new({
                                                                    NumberSequenceKeypoint.new(0, 1),
                                                                    NumberSequenceKeypoint.new(0.6, 0.75),
                                                                    NumberSequenceKeypoint.new(1, 0)
                                                                }),
                                                                Rotation = 90
                                                            }
                                                        }
                                                    },
                                                    Shine = scope:Shine({
                                                        Size = UDim2.fromScale(1.5, 1.5),
                                                        Position = UDim2.fromScale(0.5, 0.6),
                                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                                        Gradient = scope:Output(Utils.overlayGradient, gradient),
                                                        Transparency = 0.5,
                                                        ZIndex = -70,

                                                        [Children] = scope:New "UIAspectRatioConstraint" {}
                                                    }),
                                                    scope:Stroke({
                                                        Thickness = 4,
                                                        CornerRadius = Constants.CornerRadius.Menu,
                                                        ZIndex = 50
                                                    }),
                                                    scope:Stroke({
                                                        Thickness = 2,
                                                        Inset = 4,
                                                        Color = Colors.White,
                                                        Transparency = 0.5,
                                                        CornerRadius = Constants.CornerRadius.Menu - UDim.new(0, 4),
                                                        ZIndex = 50,

                                                        [Children] = scope:New "UIGradient" {
                                                            Color = gradient,
                                                            Rotation = 90
                                                        }
                                                    })
                                                } :: Fusion.Child,
                                                Overlay = {
                                                    Description = scope:Block({
                                                        Size = UDim2.new(1, 0, 0, 56),
                                                        Position = UDim2.new(0, 0, 1, -8),
                                                        AnchorPoint = Vector2.yAxis,
                                                        AutomaticSize = Enum.AutomaticSize.None,
                                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                        BackgroundColor3 = Colors.Black,
                                                        BackgroundTransparency = 0.25,

                                                        [Children] = {
                                                            scope:New "UIGradient" {
                                                                Transparency = NumberSequence.new({
                                                                    NumberSequenceKeypoint.new(0, 1),
                                                                    NumberSequenceKeypoint.new(0.2, 0),
                                                                    NumberSequenceKeypoint.new(0.8, 0),
                                                                    NumberSequenceKeypoint.new(1, 1)
                                                                })
                                                            },
                                                            scope:StyledTextLabel({
                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                Text = bannerStates.Description,
                                                                TextSize = 24,
                                                                TextGradient = scope:Output(
                                                                    Utils.overlayGradient,
                                                                    gradient,
                                                                    Colors.White,
                                                                    0.5
                                                                )
                                                            })
                                                        }
                                                    })
                                                },
                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            }),
                                            Actions = scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                                Padding = UDim.new(0, 16),
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    AutoSell = scope:PrimaryButton({
                                                        Size = UDim2.fromOffset(0, 72),
                                                        Text = "Auto Sell",
                                                        TextSize = 24,
                                                        Icon = Images.Icons_26px.Settings,
                                                        Gradient = Colors.Gradients.Grey,
                                                        LayoutOrder = 1,

                                                        [Children] = scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Custom,
                                                            GrowRatio = 3
                                                        }
                                                    }),
                                                    scope:ForPairs(SUMMON_AMOUNTS, function(
                                                        use,
                                                        scope: typeof(scope),
                                                        index: number,
                                                        amount: number
                                                    )
                                                        return index,
                                                            scope:BuyButton({
                                                                Size = UDim2.fromOffset(0, 72),
                                                                BuyText = `Summon x{amount}`,
                                                                BuyAmount = amount,
                                                                Price = bannerStates.Cost,
                                                                Currency = bannerStates.Currency,
                                                                TextSize = 24,
                                                                Gradient = Colors.Gradients.Green,
                                                                LayoutOrder = 10 + index,

                                                                [OnEvent("Activated")] = function()
                                                                    Actions.Summon(peek(selectedBanner), amount)
                                                                end,

                                                                [Children] = scope:New "UIFlexItem" {
                                                                    FlexMode = Enum.UIFlexMode.Custom,
                                                                    GrowRatio = 4
                                                                }
                                                            })
                                                    end)
                                                }
                                            })
                                        }
                                    }),
                                    Side = scope:Block({
                                        Size = UDim2.new(0, 400, 1, 0),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Padding = UDim.new(0, 16),
                                        LayoutOrder = 10,

                                        [Children] = {
                                            Rates = scope:DarkGrayBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Padding = UDim.new(0, 8),

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    panelHeader("Summon Rates", Images.Icons_26px.Dice, 1),
                                                    scope:ForPairs(RATE_ORDER, function(
                                                        use,
                                                        scope: typeof(scope),
                                                        index: number,
                                                        rarity: Rarity
                                                    )
                                                        local chance = scope:KeyOf(rawRates, rarity, "Chance")

                                                        return index,
                                                            scope:Computed(
                                                                function(use, scope: typeof(scope)): Instance?
                                                                    if not use(chance) then
                                                                        return nil
                                                                    end

                                                                    return scope:StyledBlock({
                                                                        Size = UDim2.new(1, 0, 0, 40),
                                                                        AutomaticSize = Enum.AutomaticSize.None,
                                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                        LayoutOrder = 10 + index,

                                                                        Content = {
                                                                            scope:New "UIPadding" {
                                                                                PaddingLeft = UDim.new(0, 12),
                                                                                PaddingRight = UDim.new(0, 12)
                                                                            },
                                                                            scope:StyledTextLabel({
                                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                                Text = rarity,
                                                                                TextSize = 22,
                                                                                TextGradient = Colors.Gradients[rarity],

                                                                                [Children] = scope:New "UIFlexItem" {
                                                                                    FlexMode = Enum.UIFlexMode.Fill
                                                                                }
                                                                            }),
                                                                            scope:StyledTextLabel({
                                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                                Text = scope:Output(function(chance)
                                                                                    return `{chance}%`
                                                                                end, chance),
                                                                                TextSize = 22,
                                                                                LayoutOrder = 10
                                                                            })
                                                                        } :: Fusion.Child,
                                                                        Styling = {
                                                                            scope:New "Frame" {
                                                                                Size = UDim2.fromScale(1, 1),
                                                                                BackgroundColor3 = Colors.Black,
                                                                                BackgroundTransparency = 0.5,

                                                                                [Children] = scope:New "UICorner" {
                                                                                    CornerRadius = Constants.CornerRadius.Block
                                                                                }
                                                                            }
                                                                        } :: Fusion.Child
                                                                    })
                                                                end
                                                            )
                                                    end)
                                                } :: Fusion.Child
                                            }),
                                            Pity = scope:DarkGrayBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Padding = UDim.new(0, 12),
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 16),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    panelHeader("Pity", Images.Icons_26px.Shield, 1),
                                                    scope:ForPairs(PITY_ORDER, function(
                                                        use,
                                                        scope: typeof(scope),
                                                        index: number,
                                                        rarity: Rarity
                                                    )
                                                        local goal = scope:KeyOf(bannerStates.Pity, rarity)
                                                        local current =
                                                            scope:Fallback(scope:KeyOf(playerPity, rarity), 0)

                                                        return index,
                                                            scope:Block({
                                                                Size = UDim2.fromScale(1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                Padding = UDim.new(0, 6),
                                                                LayoutOrder = 10 + index,

                                                                [Children] = {
                                                                    scope:Block({
                                                                        Size = UDim2.fromScale(1, 0),
                                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                                        FillDirection = Enum.FillDirection.Horizontal,

                                                                        [Children] = {
                                                                            scope:StyledTextLabel({
                                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                                Text = `{rarity} Pity`,
                                                                                TextSize = 20,
                                                                                TextGradient = Colors.Gradients[rarity],

                                                                                [Children] = scope:New "UIFlexItem" {
                                                                                    FlexMode = Enum.UIFlexMode.Fill
                                                                                }
                                                                            }),
                                                                            scope:StyledTextLabel({
                                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                                Text = scope:Computed(function(use)
                                                                                    return `{use(current) or 0}/{use(
                                                                                        goal
                                                                                    ) or 0}`
                                                                                end),
                                                                                TextSize = 18,
                                                                                TextTransparency = 0.25,
                                                                                FontFace = Font.fromName(
                                                                                    "Montserrat",
                                                                                    Enum.FontWeight.Bold
                                                                                ),
                                                                                LayoutOrder = 10
                                                                            })
                                                                        }
                                                                    }),
                                                                    scope:Bar({
                                                                        Size = UDim2.new(1, 0, 0, 10),
                                                                        Progress = scope:Computed(function(use)
                                                                            return math.clamp(
                                                                                (use(current) or 0)
                                                                                    / math.max(use(goal) or 1, 1),
                                                                                0,
                                                                                1
                                                                            )
                                                                        end),
                                                                        Gradient = Colors.Gradients[rarity],
                                                                        LayoutOrder = 10
                                                                    })
                                                                }
                                                            })
                                                    end)
                                                } :: Fusion.Child
                                            }),
                                            Info = scope:DarkGrayBlock({
                                                Size = UDim2.fromScale(1, 1),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 20,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    panelHeader("About", Images.Icons_26px.Question, 1),
                                                    scope:StyledTextLabel({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Text = scope:Fallback(
                                                            bannerStates.FullDescription,
                                                            bannerStates.Description
                                                        ),
                                                        TextSize = 18,
                                                        TextTransparency = 0.25,
                                                        TextWrapped = true,
                                                        TextXAlignment = Enum.TextXAlignment.Left,
                                                        TextYAlignment = Enum.TextYAlignment.Top,
                                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                        LayoutOrder = 10
                                                    })
                                                } :: Fusion.Child,
                                                [Children] = scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                }
                                            })
                                        }
                                    })
                                }
                            })
                        } :: Fusion.Child,
                        Styling = {
                            Background = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                ZIndex = -100,

                                [Children] = {
                                    scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.White,
                                        BackgroundTransparency = 0.6,

                                        [Children] = scope:New "UIGradient" {
                                            Color = gradient,
                                            Transparency = NumberSequence.new(1, 0),
                                            Rotation = 90
                                        }
                                    },
                                    scope:Checkered({
                                        Size = UDim2.fromScale(1, 1),
                                        ImageTransparency = 0.85
                                    })
                                }
                            },
                            scope:DirectionalSpecks({
                                Gradient = scope:Output(Utils.overlayGradient, gradient),
                                Direction = -Vector2.yAxis,
                                Count = 24,
                                ClipsDescendants = true
                            })
                        } :: Fusion.Child,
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
                },
                [Children] = {
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    }
                }
            })
        }
    }))
end
