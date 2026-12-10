local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local BannerProcessor = require(Package.Components.Processors.Banner)
local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    PityBar = require(Package.Components.Menu.Summon.PityBar),
    ProductProcessor = require(Package.Components.Processors.Asset.Product)
}

type Properties = PromptWindow.Properties & {
    BannerStates: BannerProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(960, 0),
    Padding = UDim.new(0, 12),
    NextStackOrder = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local bannerStates = props.BannerStates

    -- States
    local orderedRarities = scope:Computed(function(use, scope: typeof(scope))
        local rates = use(bannerStates.Rates) or {}
        local output = {}

        for rarity, rarityInfo in rates do
            table.insert(output, rarity)
        end
        table.sort(output, function(a, b)
            local infoA, infoB = rates[a], rates[b]
            local chanceA = infoA.Chance or 0
            local chanceB = infoB.Chance or 0

            if chanceA ~= chanceB then
                return chanceA > chanceB
            end
            return a < b
        end)
        return output
    end)

    local selectedRarity = scope:Value()
    local rarityUnits = scope:Fallback(scope:KeyOf(bannerStates.CurrentPool, selectedRarity), {})
    local rarityPity = scope:KeyOf(bannerStates.Pity, selectedRarity)
    local hasPity = scope:IsValid(rarityPity, "number")
    local unitCount = scope:Length(rarityUnits)
    local levelRequirement = scope:KeyOf(Dependencies.Information.BannerInfo.LevelRequirements, selectedRarity)
    local isLocked = scope:KeyOf(bannerStates.LockedRarities, selectedRarity)

    scope:Observer(orderedRarities):onBind(function()
        local rarities = peek(orderedRarities)
        if not table.find(rarities, peek(selectedRarity)) then
            selectedRarity:set(rarities[1])
        end
    end)

    -- Styling
    local gradient = scope:Fallback(scope:KeyOf(Colors.Gradients, selectedRarity), bannerStates.Gradient)

    scope:PromptWindow(Utils.merge(props, {
        Gradient = bannerStates.Gradient,

        [Children] = {
            scope:New "UIPadding" {
                PaddingBottom = UDim.new(0, 12)
            },
            Header = scope:PromptHeader({
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local bannerName = use(bannerStates.Name)
                    return `{bannerName} Banner`
                end),
                TextSize = 28,
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = bannerStates.Gradient,
                    Keypoints = 4
                }),
                GradientRotation = 0,

                [Children] = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Banner Rates",
                        TextSize = 20,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 10
                    })
                }
            }),
            Description = scope:Computed(function(use, scope: typeof(scope))
                if use(bannerStates.HasFullDescription) then
                    return scope:StyledBlock({
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Vertical,
                        VerticalAlignment = Enum.VerticalAlignment.Top,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:ForPairs(
                                bannerStates.SplitDescription,
                                function(use, scope: typeof(scope), index: number, description: string)
                                    if description == "" then
                                        return
                                    end

                                    return index,
                                        scope:StyledTextLabel({
                                            Size = UDim2.new(1, 0, 0, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = description,
                                            TextSize = 17,
                                            TextTransparency = 0.25,
                                            TextWrapped = true,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            LayoutOrder = index
                                        })
                                end
                            )
                        },
                        Styling = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.5,
                            BackgroundColor3 = Colors.DarkerGray,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = UDim.new(0, 8)
                                }
                            }
                        },

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            }
                        }
                    })
                end
            end),
            OddsDisclosure = scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 10),
                LayoutOrder = 40,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 10),
                        PaddingBottom = UDim.new(0, 10),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:Icon_26px({
                        Icon = Images.Icons_26px.Dice,
                        LayoutOrder = 10
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Computed(function(use)
                            if not use(bannerStates.HasValidOdds) then
                                return "Rates are currently unavailable."
                            end
                            local text =
                                "Unit chances are per summon and include your active luck. In multiple summons, pity updates after each result."
                            if use(bannerStates.HasPityGuarantee) then
                                text =
                                    "These chances include your next summon's pity guarantee. In multiple summons, pity updates after each result."
                            end
                            return text
                                .. "\nProbabilities are rounded; total of displayed individual probabilities may not equal 100%."
                        end),
                        TextSize = 17,
                        TextTransparency = 0.25,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 20,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                },
                Styling = {
                    Fill = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0.18,
                        BackgroundColor3 = Colors.Black,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(0, 8)
                            }
                        }
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 1,
                        Color = scope:KeyOf(bannerStates.Gradient, "Keypoints", 1, "Value"),
                        Transparency = 0.65,
                        CornerRadius = UDim.new(0, 8),
                        ZIndex = 10
                    })
                },

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    }
                }
            }),
            Content = scope:Block({
                Size = UDim2.new(1, 0, 0, 360),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                LayoutOrder = 30,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Rarities = scope:StyledBlock({
                        Size = UDim2.new(0, 240, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Vertical,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:ForPairs(
                                bannerStates.Rates,
                                function(use, scope: typeof(scope), rarity: string, rateInfo)
                                    local isSelected = scope:IsEqual(selectedRarity, rarity)
                                    local levelRequirement = Dependencies.Information.BannerInfo.LevelRequirements[rarity]
                                        or 0
                                    local isLocked = scope:KeyOf(bannerStates.LockedRarities, rarity)

                                    return rarity,
                                        scope:PrimaryButton({
                                            Size = UDim2.new(1, 0, 0, 48),
                                            Text = rarity,
                                            Gradient = scope:Switch(isSelected)({
                                                [true] = scope:ScrollingGradient({
                                                    ColorSequence = gradient,
                                                    Keypoints = 4,
                                                    StepTime = 1 / 45
                                                }),
                                                [false] = ColorSequence.new(Colors.Gray)
                                            }),
                                            GradientRotation = 0,
                                            TextSize = 20,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            Icon = scope:Switch(isLocked)({
                                                [true] = Images.Icons_26px.Locked
                                            }),
                                            Outlined = isSelected,
                                            LayoutOrder = Constants.OrderedRarities[rarity] or 0,

                                            [OnEvent("Activated")] = function()
                                                selectedRarity:set(rarity)
                                            end,

                                            Content = scope:DarkTag({
                                                Text = scope:Switch(isLocked)({
                                                    Default = Dependencies.Information.BannerInfo.Odds.Format(
                                                        rateInfo.Chance
                                                    ),
                                                    [true] = `Lvl {levelRequirement}`
                                                }),
                                                TextSize = 16,
                                                LayoutOrder = 50
                                            })
                                        })
                                end
                            )
                        },
                        Styling = {
                            Fill = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0,
                                BackgroundColor3 = Colors.DarkerGray,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(0, 8)
                                    }
                                }
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkGray,
                                CornerRadius = UDim.new(0, 8),
                                ZIndex = 10
                            })
                        }
                    }),
                    Units = scope:StyledBlock({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        LayoutOrder = 20,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        },
                        Content = {
                            LevelLocked = scope:Computed(function(use, scope: typeof(scope))
                                if use(isLocked) then
                                    return scope:GradientBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Gradient = gradient,
                                        LayoutOrder = -20,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8),
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12)
                                            },
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = scope:Output(
                                                    string.format,
                                                    "Reach Level %i to summon %s units!",
                                                    levelRequirement,
                                                    selectedRarity
                                                ),
                                                TextSize = 18,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                TextWrapped = true,
                                                TextXAlignment = Enum.TextXAlignment.Left
                                            })
                                        },
                                        [Children] = scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 12),
                                            PaddingBottom = UDim.new(0, 12)
                                        }
                                    })
                                end
                            end),
                            PityBars = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasPity) then
                                    local currentPity = scope:KeyOf(
                                        Dependencies.PlayerData,
                                        "BannerData",
                                        bannerStates.Banner,
                                        "Pity",
                                        selectedRarity
                                    )
                                    local requiredPity = scope:KeyOf(bannerStates.Pity, selectedRarity)

                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        LayoutOrder = -10,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 4),
                                                PaddingLeft = UDim.new(0, 12)
                                            },
                                            scope:PityBar({
                                                Size = UDim2.new(1, 0, 0, 8),
                                                Name = selectedRarity,
                                                CurrentPity = currentPity,
                                                RequiredPity = requiredPity,
                                                BackgroundColor = Colors.DarkerGray,
                                                Gradient = scope:KeyOf(Colors.Gradients, selectedRarity)
                                            })
                                        }
                                    })
                                end
                            end),
                            scope:VirtualGrid({
                                Size = UDim2.new(1, -4, 0),
                                ScrollBarThickness = 8,
                                ScrollBarImageColor3 = scope:KeyOf(bannerStates.Gradient, "Keypoints", 1, "Value"),

                                ItemWidth = 100,
                                ItemHeight = 100,
                                ItemCount = unitCount,
                                ItemPadding = 12,

                                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                                    local bannerUnitInfo = scope:KeyOf(rarityUnits, index)
                                    local assetName = scope:KeyOf(bannerUnitInfo, "Asset")
                                    local chance = scope:KeyOf(bannerStates.OutcomeChances, assetName)

                                    return scope:Slot({
                                        Size = UDim2.fromOffset(100, 100),
                                        Asset = assetName,
                                        Header = scope:Computed(function(use, scope: typeof(scope))
                                            if use(isLocked) then
                                                return
                                            end
                                            local chance = use(chance) or 0
                                            return Dependencies.Information.BannerInfo.Odds.Format(chance)
                                        end),
                                        DisplayType = "Inventory",
                                        Disabled = isLocked,

                                        [Children] = scope:New "UIScale" {
                                            Scale = 100 / 100
                                        }
                                    })
                                end,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12),
                                        PaddingLeft = UDim.new(0, 12)
                                    }
                                }
                            })
                        }
                    })
                }
            })
        }
    }))
    return scope
end
