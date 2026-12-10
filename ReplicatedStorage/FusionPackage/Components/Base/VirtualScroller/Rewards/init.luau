local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local GroupEnemyDrops = require(script.GroupEnemyDrops)
local RewardProcessor = require(Package.Components.Processors.Reward)
local Components = {
    Block = require(Package.Components.Base.Block),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    ThrottledCount = require(Package.Components.Processors.ThrottledCount),
    MergedRewards = require(Package.Components.Processors.MergedRewards),
    RewardProcessor = require(Package.Components.Processors.Reward),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    Burst = require(Package.Components.Effects.Burst)
}

type Properties = {
    Rewards: Fusion.UsedAs<{ Types.RewardEntry }?>,
    SelectedIndex: Fusion.UsedAs<number>?,
    Alpha: Fusion.UsedAs<number>?,
    BypassesLimit: Fusion.UsedAs<boolean>?,
    OnSlotActivated: ((slotIndex: number) -> ())?,

    Size: Fusion.UsedAs<UDim2>?,
    ScrollBarThickness: Fusion.UsedAs<number>?,
    ScrollBarImageColor3: Fusion.UsedAs<Color3>?,
    ItemHeight: Fusion.UsedAs<number>?,
    ItemPadding: Fusion.UsedAs<number>?,
    SlotSize: Fusion.UsedAs<number>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    FillFromEnd: Fusion.UsedAs<boolean>?,
    HorizontalPadding: Fusion.UsedAs<UDim>?,
    VerticalPadding: Fusion.UsedAs<UDim>?,

    Claimed: Fusion.UsedAs<boolean>?,
    Disabled: Fusion.UsedAs<boolean>?,
    HideChance: Fusion.UsedAs<boolean>?,
    HidePreview: boolean?,
    Unsorted: boolean?,
    Unmerged: boolean?,
    GroupEnemyDrops: boolean?,
    Throttled: boolean?,
    SlotContentConstructor: ((scope: Fusion.Scope<any>, assetStates: RewardProcessor.State) -> any)?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    ScrollingDirection = Enum.ScrollingDirection.X,
    SlotSize = 100,
    ItemHeight = 100,
    ItemPadding = 8
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local slotSize = props.SlotSize or 100
    local itemHeight = props.ItemHeight or 100
    local itemPadding = props.ItemPadding or 8

    local rewards = if props.Unmerged then props.Rewards else scope:MergedRewards(props.Rewards)
    local expandedGroups = scope:Value({ Source = nil, Assets = {} })
    local sortedRewards = scope:AssetSorter({
        Assets = rewards,
        Sorter = "Rewards",
        Disabled = props.Unsorted
    })
    local displayedRewards = scope:Computed(function(use)
        local source = use(rewards) or {}
        local ordered = {}
        for _, index in use(sortedRewards) do
            table.insert(ordered, source[index])
        end

        local expanded = use(expandedGroups)
        local assets = if expanded.Source == source then expanded.Assets else {}
        return GroupEnemyDrops(ordered, assets, props.GroupEnemyDrops ~= false and not props.Unmerged)
    end)
    local rewardCount = scope:Length(displayedRewards)
    local isLoaded = scope:Value(props.Throttled)

    if props.Throttled then
        local finalCount = rewardCount
        rewardCount = scope:ThrottledCount(rewardCount, 1 / 15)

        scope:Observer(rewardCount):onChange(function()
            local rewardCount = peek(rewardCount) or 0
            local finalCount = peek(finalCount) or 0

            scope:PlaySound("ShowReward", 0.1)

            table.insert(
                scope,
                task.defer(function()
                    isLoaded:set(rewardCount >= finalCount)
                end)
            )
        end)
    end

    return scope:VirtualScroller(Utils.merge(props, {
        ItemHeight = itemHeight,
        ItemPadding = itemPadding,
        ItemCount = rewardCount,

        RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
            -- States
            local displayEntry = scope:KeyOf(displayedRewards, index)
            local rewardEntry = scope:KeyOf(displayEntry, "Reward")
            local sourceIndex = scope:KeyOf(displayEntry, "SourceIndex")
            local groupSize = scope:KeyOf(displayEntry, "GroupSize")
            local isExpanded = scope:KeyOf(displayEntry, "Expanded")
            local rewardStates = scope:RewardProcessor(rewardEntry)

            local isSelected = scope:IsEqual(props.SelectedIndex, sourceIndex)
            local hasEntry = scope:IsValid(rewardEntry, "table")

            -- Callbacks
            local onActivated = scope:Computed(function(use)
                local entry = use(displayEntry)
                if not entry then
                    return
                end

                if entry.GroupAsset then
                    return function()
                        if peek(props.Disabled) then
                            return
                        end

                        local source = peek(rewards)
                        local previous = peek(expandedGroups)
                        local assets = if previous.Source == source then table.clone(previous.Assets) else {}
                        assets[entry.GroupAsset] = not assets[entry.GroupAsset]
                        expandedGroups:set({ Source = source, Assets = assets })
                    end
                end
                if props.OnSlotActivated then
                    return function()
                        props.OnSlotActivated(entry.SourceIndex)
                    end
                end
            end)

            -- Styling
            local intro = props.Alpha or scope:Intro(15)
            local isEffectVisible = scope:Value(false)

            local scale = scope:Computed(function(use, scope: typeof(scope))
                local slotSize = use(slotSize)
                local itemHeight = use(itemHeight)
                return itemHeight / slotSize
            end)

            if props.Throttled then
                scope:Observer(rewardCount):onBind(function()
                    if peek(isLoaded) then
                        return
                    end
                    isEffectVisible:set(peek(rewardCount) >= peek(index))
                end)
            end

            return scope:New "Frame" {
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local itemHeight = use(itemHeight)
                    return UDim2.fromOffset(itemHeight, itemHeight)
                end),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:RewardSlot({
                        Size = scope:Output(UDim2.fromOffset, slotSize, slotSize),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        RewardStates = rewardStates,
                        EnemyDropGroupSize = groupSize,
                        EnemyDropGroupExpanded = isExpanded,
                        SlotContent = scope:Computed(function(use, scope: typeof(scope))
                            local contentConstructor = use(props.SlotContentConstructor)
                            if contentConstructor then
                                return contentConstructor(scope, rewardStates)
                            end
                        end),
                        Selected = isSelected,
                        Outlined = isSelected,
                        Interactable = hasEntry,
                        Claimed = props.Claimed,
                        Disabled = props.Disabled,
                        HideChance = props.HideChance,
                        BypassesLimit = props.BypassesLimit,
                        DisplayType = props.DisplayType,
                        PityData = props.PityData,
                        -- HidePreview = true,

                        [Keys.TooltipPosition] = props[Keys.TooltipPosition],
                        [OnEvent("Activated")] = onActivated,

                        [Children] = scope:New "UIScale" {
                            Scale = scope:Lerp(0, scale, intro)
                        }
                    }),
                    Effects = scope:Computed(function(use, scope: typeof(scope))
                        if use(isEffectVisible) then
                            local gradient = scope:Output(Utils.overlay, rewardStates.Gradient)

                            return scope:SparkleRing({
                                Size = UDim2.fromScale(1.5, 1.5),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Gradient = gradient,
                                GradientRotation = 45,
                                ZIndex = 10
                            })
                        end
                    end)
                }
            }
        end
    }))
end
