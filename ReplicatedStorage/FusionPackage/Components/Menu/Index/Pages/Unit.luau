local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    AssetFilter = require(Package.Components.Processors.Filters.Assets),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedRarity = scope:Value("Rare")
    local selectedCategory = scope:GetState("Index_SelectedCategory")
    local searchText = scope:GetState("Index_SearchText")
    local categoryIndexData = scope:KeyOf(Dependencies.PlayerData, "Index", selectedCategory)
    local categoryRewards = scope:KeyOf(Dependencies.IndexRewards, selectedCategory)

    local displayedAssets = scope:Computed(function(use, scope: typeof(scope))
        local assets = Dependencies.Information.Units
        local output = {}

        for assetName, assetInfo in assets do
            if assetInfo.Hidden then
                continue
            end

            table.insert(output, {
                Asset = assetName
            })
            table.insert(output, {
                Asset = assetName,
                Shiny = true
            })
        end
        return output
    end)
    local searchedAssets = scope:AssetSearcher({
        Assets = displayedAssets,
        Text = searchText
    })
    local filteredAssets = scope:AssetFilter({
        Assets = searchedAssets,
        Filters = scope:Computed(function(use, scope: typeof(scope))
            local selectedRarity = use(selectedRarity)
            return { Rarity = { [selectedRarity] = true } }
        end)
    })
    local sortedAssets = scope:AssetSorter({
        Assets = filteredAssets,
        Sorter = "UnitIndex",
        Reversed = props.Reversed
    })
    local itemCount = scope:Length(sortedAssets)
    local totalItemCount = scope:Length(displayedAssets)
    local indexedItemCount = scope:Length(categoryIndexData)

    local hasUnclaimedRewards = scope:Computed(function(use, scope: typeof(scope))
        local categoryIndexData = use(categoryIndexData) or {}

        for _, data in categoryIndexData do
            if data.Claimed == false and not data.Unclaimable then
                return true
            end
        end
        return false
    end)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = Colors.Gradients.BrightYellow

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Left = scope:StyledBlock({
                Size = UDim2.new(0, 240, 1, 0),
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
                    Rarities = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:ForPairs(
                                { "Rare", "Epic", "Legendary", "Mythic", "Exclusive", "Secret" },
                                function(use, scope: typeof(scope), index: number, rarity: string)
                                    local isSelected = scope:IsEqual(selectedRarity, rarity)

                                    return index,
                                        scope:PrimaryButton({
                                            Size = UDim2.new(1, 0, 0, 52),
                                            Text = rarity,
                                            TextSize = 22,
                                            Gradient = scope:Switch(isSelected)({
                                                [true] = scope:ScrollingGradient({
                                                    ColorSequence = scope:Fallback(
                                                        scope:KeyOf(Colors.Gradients, rarity),
                                                        Colors.Gradients.Grey
                                                    ),
                                                    Keypoints = 4,
                                                    StepTime = 1 / 45
                                                }),
                                                [false] = ColorSequence.new(Colors.Gray)
                                            }),
                                            GradientRotation = 0,
                                            Outlined = isSelected,
                                            LayoutOrder = index,

                                            [OnEvent("Activated")] = function()
                                                selectedRarity:set(rarity)
                                            end
                                        })
                                end
                            )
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
            Content = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Vertical,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Grid = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,

                        Content = scope:VirtualGrid({
                            Size = UDim2.new(1, -4, 1, 0),
                            ItemHeight = 130,
                            ItemWidth = 130,
                            ItemCount = itemCount,
                            ItemPadding = 10,
                            ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                            ScrollBarThickness = 10,
                            RecycleCacheCount = 10,
                            ClipsDescendants = true,
                            LayoutOrder = props.LayoutOrder,
                            ZIndex = props.ZIndex,

                            RenderItem = function(scope: Fusion.Scope, index: Fusion.Value<number>)
                                local scope = innerScope(scope, Fusion, State, Components)

                                local button = scope:Value()
                                local buttonStates = scope:ButtonStates(button)
                                local displayIndex = scope:KeyOf(sortedAssets, index)
                                local displayData = scope:KeyOf(displayedAssets, displayIndex)
                                local assetName = scope:KeyOf(displayData, "Asset")
                                local isShiny = scope:Fallback(scope:KeyOf(displayData, "Shiny"), false)

                                local indexKey = scope:Switch(isShiny)({
                                    [true] = scope:Output(string.format, "%s_Shiny", assetName),
                                    Default = assetName
                                })
                                local indexData = scope:KeyOf(categoryIndexData, indexKey)
                                local isUnlocked = scope:KeyOf(indexData, "Obtained")
                                local isClaimed = scope:KeyOf(indexData, "Claimed")
                                local isClaimable = scope:And(isUnlocked, scope:Not(isClaimed))

                                return button:set(scope:Slot({
                                    Size = UDim2.fromOffset(130, 130),
                                    Data = displayData,
                                    Hidden = scope:Not(isClaimed),
                                    Disabled = scope:Not(isUnlocked),
                                    Outlined = isClaimable,
                                    DisplayType = "Textless",

                                    [Keys.TooltipPosition] = Vector2.new(1, 0.5),

                                    [OnEvent("Activated")] = function()
                                        if not peek(isClaimable) then
                                            return
                                        end
                                        Actions.IndexClaimReward(peek(selectedCategory), peek(assetName), {
                                            Shiny = peek(isShiny)
                                        })
                                    end,

                                    [Children] = {
                                        scope:Computed(function(use, scope: typeof(scope))
                                            if use(isUnlocked) and not use(isClaimed) then
                                                local assetStates = scope:AssetInfoProcessor(assetName)
                                                local isEvolved = scope:Output(Actions.IsEvolvedUnit, assetName)
                                                local shinyKey = scope:ToString(isShiny)
                                                local evolvedKey = scope:ToString(isEvolved)
                                                local rewardEntry = scope:KeyOf(
                                                    categoryRewards,
                                                    assetStates.Rarity,
                                                    shinyKey,
                                                    evolvedKey,
                                                    1
                                                )
                                                local assetName = scope:KeyOf(rewardEntry, "Asset")
                                                local amount = scope:KeyOf(rewardEntry, "Amount")

                                                return scope:AssetIcon({
                                                    Size = scope:Lerp(
                                                        UDim2.fromScale(0.8, 0.8),
                                                        UDim2.fromScale(1, 1),
                                                        buttonStates.Spring
                                                    ),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Asset = assetName,
                                                    Amount = amount,
                                                    Shining = true,
                                                    HasTooltip = true,
                                                    ZIndex = 100
                                                })
                                            end
                                        end),
                                        -- Hacky workaround to play effect from data
                                        -- change alone
                                        SparkleRing = scope:Computed(function(use, scope: typeof(scope))
                                            local indexKey = use(indexKey)
                                            local container = scope:New "Frame" {
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundTransparency = 1,
                                                ZIndex = 200
                                            }

                                            table.insert(
                                                scope,
                                                task.delay(0.1, function()
                                                    scope:Observer(isClaimed):onChange(function()
                                                        scope:SparkleRing({
                                                            Size = UDim2.fromScale(1.5, 1.5),
                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                            Gradient = Colors.Gradients.TraitReroll,
                                                            Parent = container
                                                        })
                                                    end)
                                                end)
                                            )
                                            return container
                                        end)
                                    }
                                }))
                            end,

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingTop = scope:Lerp(UDim.new(0, 48), UDim.new(0, 16), intro),
                                    PaddingBottom = UDim.new(0, 120)
                                }
                            }
                        }),
                        Overlay = {
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkGray,
                                CornerRadius = UDim.new(0, 8)
                            })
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
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 10,

                        Content = {
                            -- scope:PrimaryButton { Size = UDim2.fromOffset(0, 64), Text =
                            -- "Milestones", TextSize = 24, Gradient =
                            -- Colors.Gradients.Grey, },
                            scope:StyledBlock({
                                Size = UDim2.fromOffset(0, 64),
                                AutomaticSize = Enum.AutomaticSize.X,
                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 24),
                                        PaddingRight = UDim.new(0, 24)
                                    },
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local totalItemCount = use(totalItemCount)
                                            local indexedItemCount = use(indexedItemCount)

                                            return `{Utils.formatNumber(indexedItemCount)}`
                                                .. `/{Utils.formatNumber(totalItemCount)} Indexed`
                                        end),
                                        TextSize = 24
                                    })
                                },
                                Styling = {
                                    scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.DarkerGray,

                                        [Children] = scope:New "UICorner" {
                                            CornerRadius = UDim.new(0, 6)
                                        }
                                    },
                                    scope:Stroke({
                                        Thickness = 2,
                                        Inset = 2,
                                        Color = Colors.DarkGray,
                                        CornerRadius = UDim.new(0, 6)
                                    })
                                }
                            }),
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 64),
                                Text = "Claim All",
                                TextSize = 24,
                                Gradient = Colors.Gradients.Green,
                                Disabled = scope:Not(hasUnclaimedRewards),
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = function()
                                    Actions.IndexClaimAllRewards()
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    })
                }
            })
        }
    }))
end
