local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local RewardProcessor = require(Package.Components.Processors.Reward)
local Components = {
    LootboxRewardsProcessor = require(Package.Components.Processors.LootboxRewards),
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualGrid = require(Package.Components.Base.VirtualGrid.Black),
    RewardGrid = require(Package.Components.Base.VirtualGrid.Rewards),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    ModelButton = require(Package.Components.Base.Button.Model),
    PointerOutline = require(Package.Components.Decals.PointerOutline),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Flow = require(Package.Components.Effects.Flow),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    SparkleBurst = require(Package.Components.Effects.SparkleBurst),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetCountProcessor = require(Package.Components.Processors.Asset.AssetCount),
    InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    AutoSellSettingsPrompt = require(Package.Components.Menu.QuickOpenLootbox.AutoSellSettings)
}

export type Properties = {
    Asset: Fusion.UsedAs<string>?,
    Assets: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnLootboxOpen: ((assetName: string) -> { Types.RewardEntry })?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(960, 640),
    HeaderHeight = 64,
    Gradient = Colors.Gradients.ResourceDrill,
    OnLootboxOpen = Actions.QuickOpenLootbox
}

local function getWarningText(unreceivableAssets: { string })
    local concatNames = table.concat(unreceivableAssets, ", ")
    local formattedNames = Utils.weight(Utils.transparency(concatNames, 0), "ExtraBold")
    return Utils.transparency(
        `You've reached the inventory limit for:\n{formattedNames}\n \nWould you like to continue opening anyways?`,
        0.25
    )
end

local function hasSellableAssets(lootboxName: string): boolean
    local assetInfo = Dependencies.Information:GetAsset(lootboxName)
    local rewards = assetInfo.Rewards or {}

    for _, rewardEntry in rewards do
        local assetType = Dependencies.Information:GetAssetType(rewardEntry.Asset)
        local typeInfo = Dependencies.Information.AssetTypes[assetType] or {}
        local sellValues = typeInfo.SellValues

        if sellValues then
            return true
        end
    end
    return false
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local sessionRewards = scope:Value({})
    local selectedAsset = scope:Value(peek(props.Asset))
    local isRatesOpen = scope:Value(false)

    local itemStates = scope:ItemProcessor({ Asset = selectedAsset })
    local rewards = scope:LootboxRewardsProcessor({
        Asset = itemStates.Asset,
        Rewards = scope:KeyOf(itemStates.Info, "Rewards")
    })
    local isIgnoringLimits = false

    local assetCount = scope:Length(props.Assets)
    local hasAssetSelection = scope:IsGreaterThan(assetCount, 1)
    local hasScroller = scope:IsGreaterThan(assetCount, 2)
    local isChanceHidden = scope:TKeyOf(itemStates.Info, { "ChancesHidden" })

    scope:Observer(props.Assets):onBind(function()
        local currentAsset = peek(selectedAsset)
        local assets = peek(props.Assets) or {}

        if next(assets) and not table.find(assets, currentAsset) then
            selectedAsset:set(assets[1])
        end
    end)

    -- Styling
    local intro = scope:Intro(12)
    local openSpring = scope:Spring(scope:Value(0), 15, 0.5)
    local effectParent, slot = scope:Value(), scope:Value()
    local gradient = scope:Fallback(itemStates.AssetGradient, props.Gradient)

    -- Open Animation
    local lastAmount = peek(itemStates.OwnedAmount) or 0
    local lastAsset = peek(selectedAsset)

    local function openLootboxEffects()
        openSpring:addVelocity(20)

        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.8,
            Gradient = gradient,
            Lifetime = 1,
            Rotation = 0,
            CornerRadius = Constants.CornerRadius.Block,
            Parent = effectParent
        })
        scope:DirectionalBurst({
            Size = UDim2.fromScale(1.5, 1),
            Gradient = gradient,
            Count = 6,
            Lifetime = 2,
            Direction = Vector2.xAxis,
            Parent = effectParent
        })
        scope:SparkleBurst({
            Size = UDim2.fromScale(3, 3),
            MinSize = 8,
            MaxSize = 48,
            Gradient = gradient,
            Lifetime = 2,
            Enabled = true,
            Count = 4,
            ZIndex = 10,
            Parent = slot
        })
    end
    local function tryPlayEffect()
        local newAmount = peek(itemStates.OwnedAmount) or 0
        local newAsset = peek(selectedAsset)

        if newAmount < lastAmount and newAsset == lastAsset then
            scope:PlaySound("OpenLootbox", 0.1)
            Utils.debounceCall(0.25, false, openLootboxEffects)
        end
        lastAmount, lastAsset = newAmount, newAsset
    end
    scope:Observer(itemStates.OwnedAmount):onChange(tryPlayEffect)
    scope:Observer(selectedAsset):onChange(tryPlayEffect)

    -- Functions
    local function constructSlotContent(scope: Fusion.Scope, rewardStates: RewardProcessor.State)
        local scope = innerScope(scope, Fusion, State, Components)
        local effectTime = scope:Value()

        scope:Observer(rewardStates.Amount):onBind(function()
            effectTime:set(os.clock())
        end)

        return {
            Content = scope:Frame({
                Size = UDim2.fromScale(1, 1),
                ZIndex = 1000,

                [Children] = scope:SparkleRing({
                    Size = UDim2.fromScale(1.5, 1.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Gradient = scope:Output(Utils.overlay, rewardStates.Gradient),
                    StartTime = effectTime,
                    Cleanup = false
                })
            })
        }
    end

    local function confirmIgnoreLimits(unreceivableAssets: { string })
        local thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Inventory Limit Reached",
            Icon = Images.Icons_26px.Warning,
            Text = getWarningText(unreceivableAssets),
            SubText = Utils.transparency(
                Utils.color("Rewards that exceed their inventory limits will be LOST!", Colors.Red),
                0
            ),
            DelayTime = 1,
            UniqueID = "QuickOpenLootboxConfirmation",

            AcceptText = "Continue",
            OnAccept = function()
                isIgnoringLimits = true
                coroutine.resume(thread)
            end,
            OnCancel = function()
                isIgnoringLimits = false
                coroutine.resume(thread)
            end
        })
        coroutine.yield(thread)
        return isIgnoringLimits
    end

    local function openLootbox()
        local assetName = peek(itemStates.Asset)
        local canReceive, unreceivableAssets = Actions.CanReceiveAssetRewards(assetName)

        if not canReceive and not isIgnoringLimits then
            if not confirmIgnoreLimits(unreceivableAssets) then
                return
            end
        end

        local receivedRewards = props.OnLootboxOpen(assetName, isIgnoringLimits)
        if not sessionRewards or not receivedRewards then
            return
        end

        local currentRewards = peek(sessionRewards) or {}
        Utils.Table.MutExtend(currentRewards, receivedRewards)
        local mergedRewards = Dependencies.Information:MergeRewardEntries(currentRewards, true)
        sessionRewards:set(Dependencies.Information:StackSkinRewards(mergedRewards))
    end

    local function openRates()
        isRatesOpen:set(not peek(isRatesOpen))
    end

    local function promptAutoSellSettings()
        scope:AutoSellSettingsPrompt({
            ItemStates = itemStates
        })
    end

    table.insert(scope, function()
        sessionRewards = nil
    end)

    return scope:Menu(Utils.merge(props, {
        Title = itemStates.Name,
        Gradient = gradient,

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 8),

            [Children] = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0.5, 0)
                },
                scope:CurrencyDisplay({
                    Size = UDim2.new(0.5, 0, 0, 40),
                    AutomaticSize = Enum.AutomaticSize.None,
                    BackgroundColor3 = Colors.DarkerGray,
                    Currency = itemStates.Asset
                })
            }
        }),

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            [Children] = {
                Content = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 16),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 24),
                            PaddingLeft = UDim.new(0, 24),
                            PaddingRight = UDim.new(0, 24)
                        },
                        Header = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,

                            [Children] = {
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = scope:Output(
                                        string.format,
                                        "Open %ss to earn valuable rewards!",
                                        itemStates.DisplayName
                                    ),
                                    TextSize = 22,
                                    TextTransparency = 0.25,
                                    TextWrapped = true,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "View total rewards received on the right!",
                                    TextSize = 22,
                                    TextTransparency = 0.5,
                                    TextWrapped = true,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                })
                            }
                        }),
                        scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 24),
                            Gradient = gradient,
                            LayoutOrder = 10,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 24),
                                    PaddingBottom = UDim.new(0, 24),
                                    PaddingLeft = UDim.new(0, 48),
                                    PaddingRight = UDim.new(0, 24)
                                },
                                scope:Block({
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),

                                    [Children] = {
                                        slot:set(scope:Frame({
                                            Size = UDim2.fromOffset(160, 160),

                                            [Children] = scope:Slot({
                                                Size = scope:Lerp(
                                                    UDim2.fromOffset(160, 160),
                                                    UDim2.fromOffset(140, 140),
                                                    openSpring
                                                ),
                                                Position = scope:Lerp(
                                                    UDim2.fromScale(0.5, 0.5),
                                                    UDim2.new(0.5, 24, 0.5, 0),
                                                    openSpring
                                                ),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                AssetStates = itemStates,
                                                Disabled = scope:Not(itemStates.Owned),
                                                Shining = itemStates.Owned,

                                                [Children] = scope:New "UIScale" {
                                                    Scale = 180 / 160
                                                }
                                            })
                                        })),

                                        LootboxScroller = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(hasScroller) then
                                                return
                                            end

                                            return scope:BlackVirtualScroller({
                                                Size = UDim2.fromOffset(200, 0),

                                                FillDirection = Enum.FillDirection.Horizontal,
                                                ScrollingDirection = Enum.ScrollingDirection.X,
                                                ItemCount = scope:Length(props.Assets),
                                                ItemHeight = 64,
                                                ItemWidth = 64,
                                                ItemPadding = 8,

                                                RenderItem = function(
                                                    scope: typeof(scope),
                                                    index: Fusion.UsedAs<number>
                                                )
                                                    local asset = scope:KeyOf(props.Assets, index)
                                                    local assetCount = scope:AssetCountProcessor({ Asset = asset })
                                                    local isSelected = scope:IsEqual(selectedAsset, asset)

                                                    return scope:Slot({
                                                        Size = UDim2.fromOffset(80, 80),
                                                        Asset = asset,
                                                        Header = scope:Output(Utils.formatNumber, assetCount),
                                                        Selected = isSelected,
                                                        Outlined = isSelected,
                                                        Disabled = scope:Not(isSelected),
                                                        LayoutOrder = index,

                                                        [OnEvent("Activated")] = function()
                                                            selectedAsset:set(peek(asset))
                                                        end,

                                                        [Children] = scope:New "UIScale" {
                                                            Scale = 64 / 80
                                                        }
                                                    })
                                                end
                                            })
                                        end),
                                        LootboxSelection = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(hasAssetSelection) or use(hasScroller) then
                                                return
                                            end

                                            return scope:BlackBlock({
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Padding = UDim.new(0, 8),

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12),
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12)
                                                    },
                                                    scope:ForPairs(props.Assets, function(
                                                        use,
                                                        scope: typeof(scope),
                                                        index: number,
                                                        asset: string
                                                    )
                                                        local assetCount = scope:AssetCountProcessor({ Asset = asset })
                                                        local isSelected = scope:IsEqual(selectedAsset, asset)

                                                        return index,
                                                            scope:Slot({
                                                                Size = UDim2.fromOffset(80, 80),
                                                                Asset = asset,
                                                                Header = scope:Output(Utils.formatNumber, assetCount),
                                                                Selected = isSelected,
                                                                Outlined = isSelected,
                                                                Disabled = scope:Not(isSelected),
                                                                LayoutOrder = index,

                                                                [OnEvent("Activated")] = function()
                                                                    selectedAsset:set(peek(asset))
                                                                end,

                                                                [Children] = scope:New "UIScale" {
                                                                    Scale = 64 / 80
                                                                }
                                                            })
                                                    end)
                                                }
                                            })
                                        end)
                                    }
                                }),
                                Arrow = scope:Frame({
                                    Size = UDim2.fromOffset(96, 96),
                                    LayoutOrder = 10,

                                    [Children] = scope:New "ImageLabel" {
                                        Size = UDim2.fromScale(1, 1),
                                        Position = scope:Lerp(UDim2.new(), UDim2.fromOffset(24, 0), openSpring),
                                        BackgroundTransparency = 1,
                                        Image = "rbxassetid://85387188452863",
                                        ImageColor3 = Colors.White,
                                        ImageTransparency = 0.5,

                                        [Children] = scope:New "UIGradient" {
                                            Color = scope:Output(Utils.overlay, gradient),
                                            Transparency = NumberSequence.new({
                                                NumberSequenceKeypoint.new(0, 1),
                                                NumberSequenceKeypoint.new(0.5, 0),
                                                NumberSequenceKeypoint.new(1, 0)
                                            })
                                        }
                                    }
                                }),
                                SessionRewards = scope:Block({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Padding = UDim.new(0, 12),
                                    LayoutOrder = 20,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
                                        scope:BlackVirtualGrid({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundTransparency = 0.25,
                                            Rewards = sessionRewards,
                                            SlotContentConstructor = constructSlotContent,
                                            SlotSize = 96,
                                            ItemHeight = 92,
                                            ItemPadding = 6,
                                            DisableSelection = true,
                                            BypassesLimit = true,
                                            ScrollingFrameConstructor = Components.RewardGrid,

                                            [Children] = scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        }),
                                        Rates = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(isRatesOpen) then
                                                return
                                            end

                                            local pityData = scope:TKeyOf(Dependencies.PlayerData, {
                                                "LootboxData",
                                                itemStates.Asset,
                                                "Pity"
                                            })
                                            local autoSellData = scope:TKeyOf(Dependencies.PlayerData, {
                                                "Settings",
                                                "LootboxAutoSell",
                                                itemStates.Asset
                                            }, {})

                                            local displayedRewards = scope:Computed(function(use)
                                                local rewards = use(rewards)
                                                local autoSellData = use(autoSellData)
                                                local output = {}

                                                for index, rewardEntry in rewards do
                                                    for _, isShiny in { false, true } do
                                                        local settingKey = if isShiny
                                                            then `{rewardEntry.Asset}_Shiny`
                                                            else rewardEntry.Asset
                                                        local isAutoSold = autoSellData[settingKey]
                                                        if isAutoSold then
                                                            local modifiedEntry = table.clone(rewardEntry)
                                                            modifiedEntry.Sold = true
                                                            table.insert(output, modifiedEntry)

                                                            if isShiny then
                                                                local assetData = table.clone(modifiedEntry.Data or {})
                                                                assetData.Shiny = true
                                                                modifiedEntry.Data = assetData
                                                                modifiedEntry.Chance = nil
                                                            end
                                                        elseif not isShiny then
                                                            table.insert(output, rewardEntry)
                                                        end
                                                    end
                                                end
                                                return output
                                            end)

                                            return scope:BlackVirtualScroller({
                                                Size = UDim2.fromScale(1, 0),
                                                BackgroundTransparency = 0.5,
                                                Rewards = displayedRewards,
                                                Unmerged = true,
                                                HideChance = isChanceHidden,
                                                PityData = pityData,
                                                ScrollingDirection = Enum.ScrollingDirection.X,
                                                ScrollingFrameConstructor = Components.RewardScroller,
                                                ItemHeight = 80,
                                                SlotSize = 96,
                                                Intro = intro,
                                                LayoutOrder = 10
                                            })
                                        end)
                                    }
                                })
                            },
                            Styling = scope:Frame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.DarkerGray,
                                BackgroundTransparency = 0.5,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = Constants.CornerRadius.Tooltip
                                    },
                                    scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundTransparency = 0.5,
                                        ZIndex = 5,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = Constants.CornerRadius.Tooltip
                                            },
                                            scope:New "UIGradient" {
                                                Color = gradient,
                                                Transparency = NumberSequence.new(1, 0),
                                                Rotation = 90
                                            }
                                        }
                                    },
                                    scope:DirectionalSpecks({
                                        Size = UDim2.fromScale(1, 1),
                                        Count = 24,
                                        Gradient = gradient,
                                        Direction = -Vector2.yAxis
                                    }),
                                    scope:Stroke({
                                        Thickness = 2,
                                        Inset = 2,
                                        Color = Colors.White,
                                        CornerRadius = Constants.CornerRadius.Tooltip,
                                        ZIndex = 10,

                                        [Children] = scope:New "UIGradient" {
                                            Color = gradient,
                                            Transparency = NumberSequence.new(0.75, 0),
                                            Rotation = 90
                                        }
                                    })
                                }
                            }),
                            Overlay = effectParent:set(scope:Frame({
                                Size = UDim2.fromScale(1, 1)
                            })),
                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    }
                }),
                Footer = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = UDim2.fromScale(0, 1),
                    AnchorPoint = Vector2.yAxis,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 100,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 36),
                            PaddingRight = UDim.new(0, 36)
                        },
                        Rates = scope:PrimaryButton({
                            Size = UDim2.fromOffset(180, 56),
                            Text = "Rates",
                            TextSize = 24,
                            Color = Colors.Gray,

                            [OnEvent("Activated")] = openRates
                        }),
                        scope:BuyButton({
                            Size = UDim2.fromOffset(320, 72),
                            Currency = itemStates.Asset,
                            Price = 1,
                            BuyText = "Open",
                            TextSize = 26,
                            RepeatActivationInterval = Dependencies.Information.Traits.RerollDebounce,
                            RepeatActivationKey = selectedAsset,
                            LayoutOrder = 10,

                            [Keys.Tooltip] = "Hold to Auto Open",
                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                            [OnEvent("Activated")] = openLootbox
                        }),
                        AutoSellSettings = scope:PrimaryButton({
                            Size = UDim2.fromOffset(180, 56),
                            Text = "Filters",
                            TextSize = 24,
                            Color = Colors.Gray,
                            LayoutOrder = 20,

                            [OnEvent("Activated")] = promptAutoSellSettings
                        })
                    },
                    Styling = {
                        scope:RoundFrame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.DarkerGray,
                            CornerRadius = Constants.CornerRadius.Menu,
                            CornerPosition = Vector2.new(0.5, 1)
                        })
                    }
                })
            }
        })
    }))
end
