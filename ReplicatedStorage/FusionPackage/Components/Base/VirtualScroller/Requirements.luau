local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local RequirementProcessor = require(Package.Components.Processors.Requirements)
local Components = {
    Block = require(Package.Components.Base.Block),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    Slot = require(Package.Components.Base.Slot),
    Stroke = require(Package.Components.Base.Stroke),
    RequirementProcessor = require(Package.Components.Processors.Requirements)
}

type Properties = {
    Amount: Fusion.UsedAs<number>?,
    Requirements: Fusion.UsedAs<{ Types.RequirementInfo }?>,
    RequirementStates: RequirementProcessor.State?,
    SelectedIndex: Fusion.UsedAs<number>?,
    Alpha: Fusion.UsedAs<number>?,
    OnSlotActivated: ((slotIndex: number) -> ())?,
    GetSlotProps: ((Fusion.Scope, Types.RequirementInfo, Fusion.UsedAs<number>) -> {})?,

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
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local slotSize = props.SlotSize or 110
    local itemHeight = props.ItemHeight or 100
    local itemPadding = props.ItemPadding or 8

    local requirementStates = props.RequirementStates or scope:RequirementProcessor(props)

    return scope:VirtualScroller(Utils.merge(props, {
        ItemHeight = itemHeight,
        ItemPadding = itemPadding,
        ItemCount = requirementStates.RequirementCount,

        RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
            -- States
            local requirement = scope:KeyOf(requirementStates.Requirements, index)
            local requiredAmount = scope:KeyOf(requirement, "Amount")
            local ownedAmount = scope:KeyOf(requirementStates.OwnedAmounts, index)
            local isSelected = scope:IsEqual(props.SelectedIndex, index)
            local hasSufficient = scope:KeyOf(requirementStates.SufficientStatuses, index)

            -- Styling
            local intro = props.Alpha or scope:Intro(15)

            local scale = scope:Computed(function(use, scope: typeof(scope))
                local slotSize = use(slotSize)
                local itemHeight = use(itemHeight)
                return itemHeight / slotSize
            end)

            return scope:New "Frame" {
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local itemHeight = use(itemHeight)
                    return UDim2.fromOffset(itemHeight, itemHeight)
                end),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:Computed(function(use, scope: typeof(scope))
                        local slotProps = props.GetSlotProps and props.GetSlotProps(scope, use(requirement), index)
                        return scope:Slot(Utils.merge({
                            Size = scope:Output(UDim2.fromOffset, slotSize, slotSize),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Asset = scope:KeyOf(requirement, "Asset"),
                            Header = scope:Computed(function(use, scope: typeof(scope))
                                local requiredAmount = use(requiredAmount) or 1
                                local ownedAmount = use(use(ownedAmount)) or 0
                                local craftAmount = math.max(use(props.Amount) or 1, 1)
                                local totalRequired = requiredAmount * craftAmount

                                if ownedAmount >= 1e6 then
                                    ownedAmount = Utils.convertNumber(ownedAmount)
                                else
                                    ownedAmount = Utils.formatNumber(ownedAmount)
                                end
                                if totalRequired >= 1e6 then
                                    totalRequired = Utils.convertNumber(totalRequired)
                                else
                                    totalRequired = Utils.formatNumber(totalRequired)
                                end
                                return `{ownedAmount}/{totalRequired}`
                            end),
                            Disabled = scope:Not(hasSufficient),
                            Selected = isSelected,
                            Outlined = isSelected,

                            [Keys.TooltipPosition] = props[Keys.TooltipPosition],
                            [OnEvent("Activated")] = props.OnSlotActivated and function()
                                props.OnSlotActivated(peek(index))
                            end,

                            InnerChildren = {
                                scope:Computed(function(use, scope: typeof(scope))
                                    if use(hasSufficient) then
                                        return
                                    end

                                    return scope:Stroke({
                                        Thickness = 2,
                                        Color = Colors.White,
                                        CornerRadius = Constants.CornerRadius.Slot,

                                        [Children] = scope:New "UIGradient" {
                                            Color = Colors.Gradients.BrightRed,
                                            Rotation = 90
                                        }
                                    })
                                end)
                            },

                            [Children] = scope:New "UIScale" {
                                Scale = scope:Lerp(0, scale, intro)
                            }
                        }, slotProps))
                    end)
                }
            }
        end
    }))
end
