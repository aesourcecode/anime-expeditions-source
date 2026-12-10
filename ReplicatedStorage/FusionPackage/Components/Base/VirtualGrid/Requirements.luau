local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local RequirementProcessor = require(Package.Components.Processors.Requirements)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    RequirementProcessor = require(Package.Components.Processors.Requirements)
}

type Properties = {
    Amount: Fusion.UsedAs<number>?,
    Requirements: Fusion.UsedAs<{ Types.RequirementInfo }?>,
    RequirementStates: RequirementProcessor.State,
    Size: Fusion.UsedAs<UDim2>?,
    ScrollBarThickness: Fusion.UsedAs<number>?,
    ScrollBarImageColor3: Fusion.UsedAs<Color3>?,
    ItemHeight: Fusion.UsedAs<number>?,
    ItemPadding: Fusion.UsedAs<number>?,
    SlotSize: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    FillFromEnd: Fusion.UsedAs<boolean>?,
    Padding: Fusion.UsedAs<UDim>?,
    GetSlotProps: ((Fusion.Scope, Types.RequirementInfo, Fusion.UsedAs<number>) -> {})?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local slotSize = props.SlotSize or 110
    local itemHeight = props.ItemHeight or 100
    local itemPadding = props.ItemPadding or 8
    local padding = props.Padding or UDim.new(0, 12)

    local requirementStates = props.RequirementStates
        or scope:RequirementProcessor({
            Requirements = props.Requirements
        })

    return scope:New "Frame" {
        Size = props.Size or scope:Computed(function(use, scope: typeof(scope))
            local itemHeight = use(itemHeight)
            return UDim2.new(1, 0, 0, itemHeight)
        end),
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            props[Children],

            scope:VirtualGrid({
                Size = UDim2.new(1, 0, 1, 0),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                ScrollingDirection = Enum.ScrollingDirection.X,
                ScrollBarImageColor3 = scope:Fallback(
                    props.ScrollBarImageColor3,
                    scope:KeyOf(props.Gradient, "Keypoints", 1, "Value"),
                    Colors.White
                ),
                ScrollBarThickness = props.ScrollBarThickness or 8,

                ItemWidth = itemHeight,
                ItemHeight = itemHeight,
                ItemPadding = itemPadding,
                ItemCount = requirementStates.RequirementCount,
                FillFromEnd = props.FillFromEnd,

                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                    local requirement = scope:KeyOf(requirementStates.Requirements, index)
                    local requiredAmount = scope:KeyOf(requirement, "Amount")
                    local ownedAmount = scope:KeyOf(requirementStates.OwnedAmounts, index)
                    local hasSufficient = scope:KeyOf(requirementStates.SufficientStatuses, index)

                    local intro = scope:Intro(15)
                    local scale = scope:Computed(function(use, scope: typeof(scope))
                        local slotSize = use(slotSize)
                        local itemHeight = use(itemHeight)
                        return itemHeight / slotSize
                    end)

                    scope:Observer(requirementStates.Requirements):onChange(function()
                        intro:setPosition(0)
                    end)

                    return scope:New "Frame" {
                        Size = scope:Computed(function(use, scope: typeof(scope))
                            local itemHeight = use(itemHeight)
                            return UDim2.fromOffset(itemHeight, itemHeight)
                        end),
                        BackgroundTransparency = 1,
                        LayoutOrder = index,

                        [Children] = scope:Computed(function(use, scope: typeof(scope))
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
                end,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingLeft = padding
                    },
                    props[Children]
                }
            })
        }
    }
end
