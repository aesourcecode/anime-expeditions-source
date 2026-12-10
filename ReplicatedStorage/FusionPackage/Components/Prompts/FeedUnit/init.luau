local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Sizeless = require(Package.Components.Base.Sizeless),
    Slider = require(Package.Components.Base.Slider),
    Stroke = require(Package.Components.Base.Stroke),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    Bar = require(Package.Components.Base.Bar),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Background = require(Package.Components.Prompts.Styling.Background),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    TraitProcessor = require(Package.Components.Processors.Trait),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    ExpDisplay = require(script.ExpDisplay)
}

type Properties = Prompt.Properties & {
    UnitID: Fusion.UsedAs<string>?,
    UnitData: Fusion.UsedAs<{}>?,
    OnConfirm: (itemsToUse: { [string]: number }) -> nil
}
local DefaultProperties: Properties = {
    NextStackOrder = true
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)
            local intro = scope:Intro(12)

            local feedingItems = scope:Value({})
            local selectedItem = scope:Value()
            local feedingAmount = scope:Fallback(scope:KeyOf(feedingItems, selectedItem), 0)
            local maxLevel = scope:KeyOf(Dependencies.Information.UnitLevelInfo, "MaxLevel")
            local playerItemData = Dependencies.ItemData
            local isItemSelected = scope:IsValid(selectedItem, "string")

            local selectedItemStates = scope:ItemProcessor({
                Asset = selectedItem
            })
            local unitStates = scope:UnitProcessor({
                ID = props.UnitID,
                Data = props.UnitData
            })
            local traitStates = scope:TraitProcessor(unitStates)
            local expIncrease = scope:KeyOf(traitStates.Info, "ExpIncrease")

            local expItemAmounts = scope:Computed(function(use, scope: typeof(scope))
                local assets = Dependencies.Information.Items
                local playerItemData = use(playerItemData) or {}
                local output = {}

                for itemName, itemData in playerItemData do
                    local assetInfo = Dependencies.Information:GetAsset(itemName) or {}
                    if assetInfo.SubType ~= "Food" then
                        continue
                    end

                    local itemData = use(itemData) or {}
                    local expAmount = assetInfo.EXP or 0
                    local ownedAmount = itemData.Amount or 0

                    if expAmount > 0 and ownedAmount > 0 then
                        output[itemName] = itemData.Amount
                    end
                end
                return output
            end)
            local expItemKeys = scope:StableKeys(expItemAmounts)
            local expItemValues = scope:ForPairs(expItemKeys, function(use, scope: typeof(scope), itemName: string)
                local originalAmount = scope:KeyOf(Dependencies.Assets, itemName, "EXP")

                return itemName,
                    scope:Computed(function(use)
                        local originalAmount = use(originalAmount) or 0
                        local expIncrease = use(expIncrease) or 0
                        return originalAmount * (1 + expIncrease)
                    end)
            end)

            local totalFeedExp = scope:Computed(function(use, scope: typeof(scope))
                local expItemValues = use(expItemValues)
                local feedingItems = use(feedingItems)
                local output = 0

                for itemName, amount in feedingItems do
                    local expValue = use(expItemValues[itemName]) or 0
                    output += expValue * amount
                end
                return output
            end)
            local totalFeedCount = scope:Computed(function(use, scope: typeof(scope))
                local feedingItems = use(feedingItems)
                local count = 0

                for _, amount in feedingItems do
                    count += amount
                end
                return count
            end)

            local previewExp = scope:Tween(
                scope:Computed(function(use, scope: typeof(scope))
                    local currentExp = use(unitStates.TotalExp) or 0
                    local totalFeedExp = use(totalFeedExp) or 0
                    return currentExp + totalFeedExp
                end),
                TweenInfo.new(0.4, Enum.EasingStyle.Cubic)
            )

            local previewLevel = scope:Computed(function(use, scope: typeof(scope))
                local UnitLevelInfo = Dependencies.Information.UnitLevelInfo
                if UnitLevelInfo.GetLevel then
                    local previewExp = use(previewExp)
                    return UnitLevelInfo:GetLevel(previewExp)
                end
                return use(unitStates.Level)
            end)

            local orderedExpItems = scope:Computed(function(use, scope: typeof(scope))
                local expItemValues = use(expItemValues)
                local expItemAmounts = use(expItemAmounts)
                local output = {}

                for itemName in expItemAmounts do
                    table.insert(output, itemName)
                end

                table.sort(output, function(a, b)
                    local valueA = use(expItemValues[a]) or 0
                    local valueB = use(expItemValues[b]) or 0
                    if valueA ~= valueB then
                        return valueA > valueB
                    end
                    return a < b
                end)
                return output
            end)
            local expItemCount = scope:Computed(function(use, scope: typeof(scope))
                local orderedExpItems = use(orderedExpItems)
                return #orderedExpItems
            end)
            local hasExpItems = scope:Computed(function(use, scope: typeof(scope))
                return use(expItemCount) > 0
            end)
            local hasSelectedItems = scope:Computed(function(use, scope: typeof(scope))
                return use(totalFeedExp) > 0
            end)

            local maxAllowedExp = scope:Computed(function(use, scope: typeof(scope))
                local UnitLevelInfo = Dependencies.Information.UnitLevelInfo
                if UnitLevelInfo.GetMaxPossibleEXP then
                    local maxTotalExp = UnitLevelInfo:GetMaxPossibleEXP() or 0
                    local totalExp = use(unitStates.TotalExp) or 0
                    return math.max(maxTotalExp - totalExp, 0)
                end
            end)
            local maxAllowedAmount = scope:Computed(function(use, scope: typeof(scope))
                local level = use(unitStates.Level) or 0
                local maxLevel = use(maxLevel) or 30
                if level >= maxLevel then
                    return 0
                end

                local expItemValues = use(expItemValues)
                local itemName = use(selectedItemStates.Asset)
                local expValue = use(expItemValues[itemName]) or 0
                local _unitRarity = use(unitStates.Rarity)
                local maxAllowedExp = use(maxAllowedExp) or 0
                local totalFeedExp = use(totalFeedExp)
                return math.ceil((maxAllowedExp - totalFeedExp) / expValue)
            end)
            local maxFeedAmount = scope:Computed(function(use, scope: typeof(scope))
                local maxAllowedAmount = use(maxAllowedAmount) or 0
                local feedingAmount = use(feedingAmount) or 0
                local ownedAmount = use(selectedItemStates.OwnedAmount) or 0
                return math.clamp(maxAllowedAmount + feedingAmount, 0, ownedAmount)
            end)

            selectedItem:set(peek(orderedExpItems)[1])

            -- Navigation
            local addAllButton = scope:Value()
            local addButton = scope:Value()
            local confirmButton = scope:Value()

            return scope:Block({
                Size = UDim2.fromOffset(640, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = scope:Lerp(Vector2.new(0.5, 0.25), Vector2.new(0.5, 0.5), intro),
                Parent = props.Parent,

                [Children] = {
                    props[Children],

                    scope:New "UIScale" {
                        Scale = scope:DeviceScale()
                    },

                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Vertical,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 12),

                        [Children] = {
                            Preview = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                LayoutOrder = 1,

                                [Children] = {
                                    Content = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        Padding = UDim.new(0, 24),

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 24),
                                                PaddingBottom = UDim.new(0, 12),
                                                PaddingLeft = UDim.new(0, 18),
                                                PaddingRight = UDim.new(0, 18)
                                            },
                                            scope:Slot({
                                                Size = UDim2.fromOffset(128, 128),
                                                Asset = unitStates.Asset,
                                                Data = scope:Computed(function(use, scope: typeof(scope))
                                                    local unitData = use(unitStates.Data) or {}
                                                    local previewLevel = use(previewLevel)
                                                    local previewExp = use(previewExp)
                                                    local previewData = table.clone(unitData)
                                                    previewData.EXP = previewExp
                                                    previewData.Level = previewLevel
                                                    return previewData
                                                end),
                                                DisplayType = "Inventory"
                                            }),
                                            Right = scope:Block({
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Padding = UDim.new(0, 12),
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Fill
                                                    },
                                                    scope:ExpDisplay({
                                                        Exp = previewExp,
                                                        Level = previewLevel
                                                    }),
                                                    FeedLabel = scope:New "Frame" {
                                                        Size = UDim2.new(1, 0, 0, 18 + 16),
                                                        BackgroundTransparency = 0,
                                                        BackgroundColor3 = Colors.Black,
                                                        LayoutOrder = 10,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = UDim.new(0, 6)
                                                            },
                                                            scope:New "UIPadding" {
                                                                PaddingLeft = UDim.new(0, 12),
                                                                PaddingRight = UDim.new(0, 12)
                                                            },
                                                            Left = scope:StyledTextLabel({
                                                                Size = UDim2.new(1, 0, 0, 16),
                                                                Position = UDim2.fromScale(0, 0.5),
                                                                AnchorPoint = Vector2.new(0, 0.5),
                                                                Text = scope:Computed(function(
                                                                    use,
                                                                    scope: typeof(scope)
                                                                )
                                                                    local totalFeedCount = use(totalFeedCount)
                                                                    local suffix = if totalFeedCount ~= 1
                                                                        then "s"
                                                                        else ""
                                                                    return `Feeding {Utils.transparency(
                                                                        Utils.weight(
                                                                            Utils.formatNumber(totalFeedCount),
                                                                            "ExtraBold"
                                                                        ),
                                                                        0
                                                                    )} Item{suffix}`
                                                                end),
                                                                TextSize = 18,
                                                                TextTransparency = 0.25,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.Bold
                                                                ),
                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                TextYAlignment = Enum.TextYAlignment.Center,
                                                                RichText = true
                                                            }),
                                                            Right = scope:StyledTextLabel({
                                                                Size = UDim2.new(1, 0, 0, 16),
                                                                Position = UDim2.fromScale(0, 0.5),
                                                                AnchorPoint = Vector2.new(0, 0.5),
                                                                Text = scope:Computed(function(
                                                                    use,
                                                                    scope: typeof(scope)
                                                                )
                                                                    local totalFeedExp = use(totalFeedExp)
                                                                    return `+{Utils.formatNumber(totalFeedExp)} EXP`
                                                                end),
                                                                TextSize = 20,
                                                                TextGradient = Colors.Gradients.Yen,
                                                                TextXAlignment = Enum.TextXAlignment.Right,
                                                                TextYAlignment = Enum.TextYAlignment.Center,
                                                                RichText = true
                                                            })
                                                        }
                                                    }
                                                }
                                            })
                                        }
                                    }),
                                    Styling = scope:Sizeless({
                                        ZIndex = -100,

                                        [Children] = {
                                            scope:RoundFrame({
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundColor3 = Colors.DarkerGray,
                                                CornerRadius = Constants.CornerRadius.Prompt,
                                                CornerPosition = Vector2.new(0.5, 0)
                                            })
                                        }
                                    })
                                }
                            }),
                            Slider = scope:Computed(function(use, scope: typeof(scope))
                                if use(isItemSelected) then
                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Vertical,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        Padding = UDim.new(0, 12),
                                        LayoutOrder = 2,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 18),
                                                PaddingRight = UDim.new(0, 18)
                                            },
                                            scope:Block({
                                                Size = UDim2.new(1, 0, 0, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 24),
                                                LayoutOrder = 2,

                                                [Children] = {
                                                    scope:PrimaryButton({
                                                        Size = UDim2.fromOffset(48, 40),
                                                        Icon = Images.Icons_26px.Minus,
                                                        Color = Colors.Gray,
                                                        LayoutOrder = 1,

                                                        [OnEvent("Activated")] = function()
                                                            local currentItems = peek(feedingItems)
                                                            local selectedItem = peek(selectedItem)

                                                            if
                                                                currentItems[selectedItem]
                                                                and currentItems[selectedItem] >= 1
                                                            then
                                                                currentItems[selectedItem] -= 1

                                                                if currentItems[selectedItem] == 0 then
                                                                    currentItems[selectedItem] = nil
                                                                end

                                                                feedingItems:set(currentItems)
                                                            end
                                                        end
                                                    }),
                                                    scope:Slider({
                                                        Size = UDim2.fromOffset(0, 28),
                                                        Gradient = selectedItemStates.Gradient,
                                                        Value = feedingAmount,
                                                        Min = 0,
                                                        Max = maxFeedAmount,
                                                        Step = 1,
                                                        DragUpdates = true,
                                                        OnChange = function(amount: number)
                                                            local currentItems = peek(feedingItems)
                                                            local selectedItem = peek(selectedItem)

                                                            currentItems[selectedItem] = amount
                                                            feedingItems:set(currentItems)
                                                        end,
                                                        LayoutOrder = 2,
                                                        ZIndex = 1000,

                                                        [Children] = {
                                                            scope:New "UIFlexItem" {
                                                                FlexMode = Enum.UIFlexMode.Fill
                                                            }
                                                        }
                                                    }),
                                                    addButton:set(scope:PrimaryButton({
                                                        Size = UDim2.fromOffset(48, 40),
                                                        Icon = Images.Icons_26px.Add,
                                                        Color = Colors.Gray,
                                                        LayoutOrder = 3,

                                                        [OnEvent("Activated")] = function()
                                                            local currentItems = peek(feedingItems)
                                                            local selectedItem = peek(selectedItem)
                                                            local maxFeedAmount = peek(maxFeedAmount)

                                                            if not currentItems[selectedItem] then
                                                                currentItems[selectedItem] = 1
                                                                feedingItems:set(currentItems)
                                                            elseif currentItems[selectedItem] < maxFeedAmount then
                                                                currentItems[selectedItem] += 1
                                                                feedingItems:set(currentItems)
                                                            end
                                                        end
                                                    }))
                                                }
                                            })
                                        }
                                    })
                                end
                            end),
                            Items = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 1,
                                LayoutOrder = 3,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 18),
                                        PaddingRight = UDim.new(0, 18)
                                    },
                                    scope:New "Frame" {
                                        Size = UDim2.new(1, 0, 0, 140),
                                        BackgroundColor3 = Colors.DarkerGray,
                                        BackgroundTransparency = 0,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = UDim.new(0, 8)
                                            },
                                            scope:Stroke({
                                                Thickness = 2,
                                                Inset = 2,
                                                Color = Colors.DarkGray,
                                                CornerRadius = UDim.new(0, 8),
                                                ZIndex = 10
                                            }),

                                            Items = scope:VirtualScroller({
                                                Size = UDim2.new(1, 0, 1, -4),
                                                BackgroundTransparency = 1,
                                                ScrollingDirection = Enum.ScrollingDirection.X,
                                                ScrollBarImageColor3 = Colors.White,
                                                ScrollBarThickness = 8,
                                                ItemCount = expItemCount,
                                                ItemHeight = 100,
                                                ItemPadding = 12,

                                                RenderItem = function(scope: typeof(scope), index: number)
                                                    local itemName = scope:KeyOf(orderedExpItems, index)
                                                    local feedAmount = scope:KeyOf(feedingItems, itemName)

                                                    local itemStates = scope:ItemProcessor({
                                                        Asset = itemName,
                                                        Data = scope:KeyOf(playerItemData, itemName)
                                                    })
                                                    local hasItem = scope:Computed(function(use, scope: typeof(scope))
                                                        local amount = use(itemStates.OwnedAmount)
                                                        return type(amount) == "number" and amount > 0
                                                    end)
                                                    local isSelected = scope:Computed(
                                                        function(use, scope: typeof(scope))
                                                            return use(selectedItem) == use(itemName)
                                                        end
                                                    )

                                                    return scope:Slot({
                                                        Size = UDim2.fromOffset(100, 100),
                                                        AnchorPoint = Vector2.zero,
                                                        Asset = itemName,
                                                        Amount = scope:Computed(function(use, scope: typeof(scope))
                                                            local amount = use(itemStates.OwnedAmount) or 0
                                                            local feedAmount = use(feedAmount) or 0

                                                            if feedAmount > 0 then
                                                                return `{amount - feedAmount}x {Utils.color(
                                                                    `({feedAmount}x)`,
                                                                    Colors.LightGray
                                                                )}`
                                                            end
                                                            return `{amount}x`
                                                        end),
                                                        Disabled = scope:Computed(function(use, scope: typeof(scope))
                                                            if use(isSelected) then
                                                                return false
                                                            end
                                                            local feedAmount = use(feedAmount) or 0
                                                            return feedAmount == 0
                                                        end),
                                                        Selected = isSelected,
                                                        Outlined = isSelected,
                                                        RichText = scope:IsGreaterThan(feedAmount, 0),

                                                        [OnEvent("Activated")] = function()
                                                            selectedItem:set(peek(itemName))
                                                        end,

                                                        [Children] = scope:New "UIScale" {
                                                            Scale = 100 / 100
                                                        }
                                                    })
                                                end,

                                                [Children] = {
                                                    scope:New "UIPadding" {
                                                        PaddingLeft = UDim.new(0, 16),
                                                        PaddingRight = UDim.new(0, 16),
                                                        PaddingTop = UDim.new(0, 16),
                                                        PaddingBottom = UDim.new(0, 16)
                                                    },
                                                    Empty = scope:Computed(function(use, scope: typeof(scope))
                                                        if not use(hasExpItems) then
                                                            return scope:Block({
                                                                Size = UDim2.fromScale(1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                BackgroundColor3 = Colors.Black,
                                                                BackgroundTransparency = 0,

                                                                [Children] = {
                                                                    scope:New "UICorner" {
                                                                        CornerRadius = UDim.new(0, 8)
                                                                    },
                                                                    scope:New "UIPadding" {
                                                                        PaddingLeft = UDim.new(0, 12),
                                                                        PaddingRight = UDim.new(0, 12),
                                                                        PaddingTop = UDim.new(0, 8),
                                                                        PaddingBottom = UDim.new(0, 8)
                                                                    },
                                                                    scope:StyledTextLabel({
                                                                        Size = UDim2.fromScale(1, 0),
                                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                                        Text = "No Available Food Items",
                                                                        TextSize = 18,
                                                                        TextTransparency = 0.25,
                                                                        FontFace = Font.fromName(
                                                                            "Montserrat",
                                                                            Enum.FontWeight.Bold
                                                                        )
                                                                    })
                                                                }
                                                            })
                                                        end
                                                    end)
                                                }
                                            })
                                        }
                                    }
                                }
                            },
                            Footer = scope:Block({
                                Size = UDim2.new(1, 0, 0, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                LayoutOrder = 10,

                                [Children] = {
                                    Navigation = scope:Computed(function(use, scope: typeof(scope))
                                        if use(Shared.UINavigation) ~= "FeedUnit" then
                                            return
                                        end

                                        if not use(hasSelectedItems) then
                                            scope:HighlightInput({
                                                GuiObjects = { addButton, addAllButton }
                                            })
                                        else
                                            scope:HighlightInput({
                                                GuiObjects = { confirmButton }
                                            })
                                        end
                                    end),

                                    Content = scope:Block({
                                        Size = UDim2.new(1, 0, 0, 56),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                        Padding = UDim.new(0, 8),

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8),
                                                PaddingLeft = UDim.new(0, 8),
                                                PaddingRight = UDim.new(0, 8)
                                            },
                                            Confirm = confirmButton:set(scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 56),
                                                Text = "Confirm",
                                                TextSize = 22,
                                                Color = Colors.Green,
                                                Disabled = scope:Not(hasSelectedItems),
                                                LayoutOrder = 1,

                                                [OnEvent("Activated")] = function()
                                                    props.OnConfirm(peek(feedingItems))
                                                    promptScope:doCleanup()
                                                end
                                            })),
                                            AddAll = addAllButton:set(scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 56),
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    if use(hasSelectedItems) then
                                                        return "Clear All"
                                                    end
                                                    return "Auto Add"
                                                end),
                                                TextSize = 22,
                                                Color = scope:Computed(function(use, scope: typeof(scope))
                                                    if not use(hasExpItems) then
                                                        return Colors.DarkGray
                                                    end
                                                    if use(hasSelectedItems) then
                                                        return Colors.Red
                                                    end
                                                    return Colors.AnniversaryBlue
                                                end),
                                                Interactable = hasExpItems,
                                                LayoutOrder = 1,

                                                [OnEvent("Activated")] = function()
                                                    if not peek(hasExpItems) then
                                                        return
                                                    end
                                                    if peek(hasSelectedItems) then
                                                        feedingItems:set({})
                                                    else
                                                        local level = peek(unitStates.Level)
                                                        local expToFeed = peek(maxAllowedExp)

                                                        local expItems = peek(orderedExpItems)
                                                        local expItemAmounts = peek(expItemAmounts)
                                                        local expItemValues = peek(expItemValues)
                                                        local currentFeedingItems = peek(feedingItems)

                                                        for _, itemName in expItems do
                                                            if expToFeed <= 0 then
                                                                break
                                                            end

                                                            local feedingAmount = currentFeedingItems[itemName] or 0
                                                            local ownedAmount = expItemAmounts[itemName] or 0
                                                            local availableAmount = ownedAmount - feedingAmount
                                                            local expPerItem = peek(expItemValues[itemName]) or 1
                                                            local amountToAdd = math.min(
                                                                math.ceil(expToFeed / expPerItem),
                                                                availableAmount
                                                            )

                                                            expToFeed -= amountToAdd * expPerItem

                                                            if amountToAdd > 0 then
                                                                currentFeedingItems[itemName] = feedingAmount
                                                                    + amountToAdd
                                                            end
                                                        end
                                                        feedingItems:set(currentFeedingItems)
                                                    end
                                                end
                                            })),
                                            Cancel = scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, 56),
                                                Text = "Cancel",
                                                TextSize = 22,
                                                Color = Colors.Gray,
                                                LayoutOrder = 2,

                                                [OnEvent("Activated")] = function()
                                                    promptScope:doCleanup()
                                                end
                                            })
                                        }
                                    }),
                                    Styling = scope:Sizeless({
                                        ZIndex = -100,

                                        [Children] = {
                                            scope:RoundFrame({
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundColor3 = Colors.DarkerGray,
                                                CornerRadius = Constants.CornerRadius.Prompt,
                                                CornerPosition = Vector2.new(0.5, 1)
                                            })
                                        }
                                    })
                                }
                            })
                        }
                    }),

                    Styling = scope:Sizeless({
                        ZIndex = -100,

                        [Children] = {
                            scope:Background({})
                        }
                    })
                }
            })
        end
    }))
    return promptScope
end
