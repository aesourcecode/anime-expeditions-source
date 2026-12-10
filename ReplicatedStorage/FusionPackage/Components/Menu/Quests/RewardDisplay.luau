local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    VirtualScroller = require(Package.Components.Base.VirtualScroller)
}

type Properties = {
    QuestStates: QuestDataProcessor.State,
    ItemSize: number?,
    Textless: boolean?,
    [any]: any
}

local _CORNER_RADIUS = UDim.new(0, 24)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local questStates = props.QuestStates

    local itemSize = props.ItemSize or 64
    local rewardCount = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(questStates.Rewards) or {}
        return #rewards
    end)

    return scope:VirtualScroller({
        Size = props.Size or UDim2.fromScale(1, 0),
        ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarImageColor3 = Colors.White,
        ScrollBarThickness = 12,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,

        ItemHeight = itemSize,
        ItemPadding = 8,
        ItemCount = rewardCount,
        UIScale = props.DeviceScale,

        RenderItem = function(scope: typeof(scope), index: number)
            local rewardEntry = scope:KeyOf(questStates.Rewards, index)

            local introSpring = scope:Intro(15, 0.75, (index - 1) * 0.05)

            return scope:New "Frame" {
                Size = UDim2.new(0, itemSize, 1, 0),
                BackgroundTransparency = 1,

                [Children] = scope:Slot({
                    Size = UDim2.fromOffset(props.SlotSize or 100, props.SlotSize or 100),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Asset = scope:KeyOf(rewardEntry, "Asset"),
                    Amount = scope:KeyOf(rewardEntry, "Amount"),
                    Claimed = questStates.Claimed,
                    DisplayType = if props.Textless then "Textless" else nil,
                    -- Interactable = false,

                    [Children] = scope:New "UIScale" {
                        Scale = scope:Lerp(0, props.SlotScale or itemSize / 100, introSpring)
                    }
                })
            }
        end,

        [Children] = {
            props[Children]
        }
    })
end
