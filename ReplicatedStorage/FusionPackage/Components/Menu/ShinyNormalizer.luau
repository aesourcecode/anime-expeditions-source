local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Container = require(Package.Components.Base.Container),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    AssetGrid = require(Package.Components.Base.AssetGrid)
}

type Properties = {
    [any]: any
}

local function rewardEntrySorter(a: Types.RewardEntry, b: Types.RewardEntry)
    local assetA, assetB = a.Asset, b.Asset
    local rarityA = Dependencies.Information:GetAssetRarity(assetA)
    local rarityB = Dependencies.Information:GetAssetRarity(assetB)
    local rarityOrderA = Constants.OrderedRarities[rarityA] or 100
    local rarityOrderB = Constants.OrderedRarities[rarityB] or 100
    if rarityOrderA ~= rarityOrderB then
        return rarityOrderA > rarityOrderB
    end
    return assetA < assetB
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedUnits = scope:Value({})
    local selectionCount = scope:Length(selectedUnits)
    local hasSelection = scope:IsFilled(selectedUnits)

    local units = Dependencies.UnitData
    local gridUnits = scope:Computed(function(use, scope: typeof(scope))
        local selectedUnits = use(selectedUnits) or {}
        local units = use(units) or {}
        local output = {}

        for unitId in selectedUnits do
            output[unitId] = units[unitId]
        end
        return output
    end)

    local rarityRewards = Dependencies.Information.ShinyNormalizeRewards
    local rewardPreview = scope:Computed(function(use, scope: typeof(scope))
        local gridUnits = use(gridUnits) or {}
        local output = {}

        for _, unitData in gridUnits do
            local unitData = use(unitData) or {}
            local asset = unitData.Asset
            local assetInfo = Actions.GetAssetInfo(asset) or {}
            local rarity = assetInfo.Rarity

            local rewardEntry: Types.RewardEntry = rarityRewards[rarity] or rarityRewards.Rare
            if rewardEntry then
                table.insert(output, rewardEntry)
            end
        end
        local mergedOutput = Dependencies.Information:MergeRewardEntries(output)
        table.sort(mergedOutput, rewardEntrySorter)
        return mergedOutput
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = Colors.Gradients.Exclusive

    -- Functions
    local function constructSlotContent(scope: Fusion.Scope, assetStates: AssetDataProcessor.State)
        local scope = innerScope(scope, Fusion, State, Components)

        local normalizeReward = scope:KeyOf(rarityRewards, assetStates.Rarity)
        local hasReward = scope:IsValid(normalizeReward)
        local isSelected = scope:KeyOf(selectedUnits, assetStates.ID)

        return {
            Content = scope:Computed(function(use, scope: typeof(scope))
                if use(hasReward) and use(isSelected) then
                    local amount = scope:KeyOf(normalizeReward, "Amount")

                    return scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.5,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        ZIndex = 1000,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = Constants.CornerRadius.Slot
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local amount = use(amount) or 0
                                    return `+{Utils.formatNumber(amount)}`
                                end),
                                TextSize = 28
                            }),
                            scope:AssetIcon({
                                Size = UDim2.fromOffset(36, 36),
                                Asset = scope:KeyOf(normalizeReward, "Asset"),
                                LayoutOrder = 10
                            })
                        }
                    })
                end
            end)
        }
    end

    local function onSelectUnits(selectingState: Fusion.Value<string>)
        scope:UnitSelectionPrompt({
            Title = "Shiny Normalizer",
            Gradient = gradient,
            SelectedIDs = selectedUnits,
            SelectionCount = math.huge,
            DisableUnselected = false,
            ClearSelectionsOnClose = false,

            Filters = {
                Extra = {
                    Shiny = true,
                    Locked = false,
                    InTrainingGrounds = false
                },
                Blacklist = {
                    Equipped = true
                }
            },

            SlotContentConstructor = constructSlotContent
        })
    end
    local function onUnselectUnit(assetStates: AssetDataProcessor.State)
        local assetId = peek(assetStates.ID)
        local selections = peek(selectedUnits)
        selections[assetId] = nil
        selectedUnits:set(selections)
    end
    local function onConfirm()
        local thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Normalize Confirmation",
            Text = `Are you sure you would like to normalize these shiny units?`,
            SubText = Utils.transparency(
                Utils.color("These units will PERMANENTLY lose their shiny status!", Colors.Red),
                0
            ),
            AcceptText = "Confirm",
            Assets = peek(rewardPreview),
            Icon = Images.Icons_26px.Star,
            DelayTime = 1,
            StackOrder = 2,

            OnAccept = function()
                coroutine.resume(thread, true)
            end,
            OnCancel = function()
                coroutine.resume(thread, false)
            end
        })
        return coroutine.yield()
    end

    local function onNormalize()
        if not onConfirm() then
            return
        end

        local success = Actions.NormalizeShinyUnits(peek(selectedUnits))
        if success then
            selectedUnits:set({})
        end
    end

    return scope:Menu({
        Size = UDim2.fromOffset(1080, 640),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Shiny Normalizer",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("ShinyNormalizer")
        end,

        HeaderChildren = {},

        [Children] = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Padding = UDim.new(0, 12),

            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12),
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12)
                },
                Header = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Normalize Shiny units to earn Trait Crystals!",
                            TextSize = 24,
                            TextTransparency = 0.25,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Normalized Shiny units will PERMANENTLY lose their Shiny status!",
                            TextSize = 24,
                            TextTransparency = 0.5,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                        })
                    }
                }),
                Content = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        Units = scope:Block({
                            Size = UDim2.fromScale(0, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 12),

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 6
                                },
                                Header = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 8),
                                            PaddingBottom = UDim.new(0, 8),
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "Shiny Units",
                                            TextSize = 24,
                                            TextWrapped = true,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        }
                                    }
                                }),
                                Content = scope:DarkGrayVirtualGrid({
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 1,
                                    Assets = gridUnits,
                                    AssetType = "Unit",
                                    DisableSelection = true,
                                    ScrollingFrameConstructor = Components.AssetGrid,
                                    SlotContentConstructor = constructSlotContent,
                                    LayoutOrder = 10,

                                    OnSlotActivated = onUnselectUnit,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                scope:PrimaryButton({
                                    Size = UDim2.new(1, 0, 0, 72),
                                    Text = "Select Units",
                                    TextSize = 26,
                                    Gradient = Colors.Gradients.Grey,
                                    LayoutOrder = 100,

                                    [OnEvent("Activated")] = onSelectUnits
                                })
                            }
                        }),
                        scope:New "ImageLabel" {
                            Size = UDim2.fromOffset(72, 72),
                            BackgroundTransparency = 1,
                            Image = "rbxassetid://85387188452863",
                            ImageColor3 = Colors.Gray,
                            LayoutOrder = 5
                        },
                        Rewards = scope:Block({
                            Size = UDim2.fromScale(0, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 4
                                },
                                Header = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 8),
                                            PaddingBottom = UDim.new(0, 8),
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "Normalize Rewards",
                                            TextSize = 24,
                                            TextWrapped = true,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        }
                                    }
                                }),
                                Content = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 32),
                                            PaddingBottom = UDim.new(0, 32),
                                            PaddingLeft = UDim.new(0, 24),
                                            PaddingRight = UDim.new(0, 24)
                                        },
                                        scope:New "Frame" {
                                            Size = UDim2.fromOffset(180, 180),
                                            BackgroundTransparency = 1,

                                            [Children] = {
                                                scope:RewardSlot({
                                                    Size = UDim2.fromOffset(140, 140),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    RewardEntry = scope:KeyOf(rewardPreview, 1),
                                                    DisplayType = "Inventory",
                                                    Disabled = scope:Not(hasSelection),
                                                    Shining = hasSelection,
                                                    LayoutOrder = 10,

                                                    [Children] = scope:New "UIScale" {
                                                        Scale = 180 / 140
                                                    }
                                                })
                                            }
                                        },
                                        scope:Container({
                                            Constructor = function(scope: Fusion.Scope, content: Fusion.Child)
                                                return scope:Block({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    Padding = UDim.new(0, 8),
                                                    LayoutOrder = 10,

                                                    [Children] = content
                                                })
                                            end,
                                            Content = scope:ForPairs(
                                                scope:StableKeys(rewardPreview),
                                                function(use, scope: typeof(scope), index: number)
                                                    if index == 1 then
                                                        return index
                                                    end

                                                    return index,
                                                        scope:RewardSlot({
                                                            Size = UDim2.fromOffset(96, 96),
                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                            RewardEntry = scope:KeyOf(rewardPreview, index),
                                                            DisplayType = "Inventory",
                                                            Disabled = scope:Not(hasSelection),
                                                            Shining = hasSelection,
                                                            LayoutOrder = 10,

                                                            [Children] = scope:New "UIScale" {
                                                                Scale = 96 / 96
                                                            }
                                                        })
                                                end
                                            )
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        },
                                        scope:Stroke({
                                            Thickness = 2,
                                            Inset = 2,
                                            Color = Colors.White,
                                            Transparency = 0.9,
                                            CornerRadius = UDim.new(0, 8)
                                        })
                                    },

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                scope:PrimaryButton({
                                    Size = UDim2.new(1, 0, 0, 72),
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local selectionCount = use(selectionCount)
                                        local suffix = if selectionCount == 1 then "" else "s"
                                        return `Normalize {selectionCount} Unit{suffix}`
                                    end),
                                    TextSize = 26,
                                    Gradient = gradient,
                                    Disabled = scope:Not(hasSelection),
                                    LayoutOrder = 100,

                                    [OnEvent("Activated")] = onNormalize
                                })
                            }
                        })
                    }
                })
            }
        })
    })
end
