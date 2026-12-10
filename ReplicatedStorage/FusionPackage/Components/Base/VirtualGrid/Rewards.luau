local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local RewardProcessor = require(Package.Components.Processors.Reward)
local Components = {
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    Block = require(Package.Components.Base.Block),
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
    OnSlotActivated: ((slotIndex: number, rewardStates: RewardProcessor.State) -> ())?,

    Size: Fusion.UsedAs<UDim2>?,
    ScrollBarThickness: Fusion.UsedAs<number>?,
    ScrollBarImageColor3: Fusion.UsedAs<Color3>?,
    SlotSize: Fusion.UsedAs<number>?,
    ItemHeight: Fusion.UsedAs<number>?,
    ItemPadding: Fusion.UsedAs<number>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    HorizontalPadding: Fusion.UsedAs<UDim>?,
    VerticalPadding: Fusion.UsedAs<UDim>?,

    Disabled: Fusion.UsedAs<boolean>?,
    HideChance: Fusion.UsedAs<boolean>?,
    HidePreview: boolean?,
    Unsorted: boolean?,
    Unmerged: boolean?,
    Throttled: boolean?,
    SlotContentConstructor: ((scope: Fusion.Scope<any>, rewardStates: RewardProcessor.State) -> any)?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    SlotSize = 100,
    ItemHeight = 80,
    ItemPadding = 4
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local slotSize = props.SlotSize
    local itemHeight = props.ItemHeight
    local itemPadding = props.ItemPadding

    local rewards = if props.Unmerged then props.Rewards else scope:MergedRewards(props.Rewards)
    local rewardCount = scope:Length(rewards)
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

    local sortedRewards = scope:AssetSorter({
        Assets = rewards,
        Sorter = "Rewards",
        Disabled = props.Unsorted
    })

    return scope:VirtualGrid(Utils.merge(props, {
        ItemWidth = itemHeight,
        ItemHeight = itemHeight,
        ItemPadding = itemPadding,
        ItemCount = rewardCount,

        RenderItem = function(scope: typeof(scope), index: number)
            -- States
            local sortedIndex = scope:KeyOf(sortedRewards, index)
            local rewardEntry = scope:KeyOf(rewards, sortedIndex)
            local rewardStates = scope:RewardProcessor(rewardEntry)

            local isSelected = scope:IsEqual(props.SelectedIndex, index)
            local hasEntry = scope:IsValid(rewardEntry, "table")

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
                        Selected = isSelected,
                        Outlined = isSelected,
                        Interactable = hasEntry,
                        Disabled = props.Disabled,
                        HideChance = props.HideChance,
                        BypassesLimit = props.BypassesLimit,
                        PityData = props.PityData,
                        SlotContent = scope:Computed(function(use, scope: typeof(scope))
                            local contentConstructor = use(props.SlotContentConstructor)
                            if contentConstructor then
                                return contentConstructor(scope, rewardStates)
                            end
                        end),
                        -- HidePreview = true,

                        [Keys.TooltipPosition] = props[Keys.TooltipPosition],
                        [OnEvent("Activated")] = props.OnSlotActivated and function()
                            props.OnSlotActivated(peek(index), rewardStates)
                        end,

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
