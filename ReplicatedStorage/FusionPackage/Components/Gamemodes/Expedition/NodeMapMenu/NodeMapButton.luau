local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    ButtonBase = require(Package.Components.Base.Button),
    Container = require(Package.Components.Base.Container),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    WheelDecal = require(Package.Components.Decals.Wheel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    EnemyModifierIcon = require(Package.Components.Icons.EnemyModifier),
    EnemyResistanceIcon = require(Package.Components.Icons.EnemyResistance),
    NodeTooltip = require(Package.Components.Gamemodes.Expedition.NodeTooltip),
    MergedRewards = require(Package.Components.Processors.MergedRewards),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets)
}

type Properties = ButtonBase.Properties & StyledBlock.Properties & {
    Node: Fusion.UsedAs<{}>,
    IsGoal: Fusion.UsedAs<boolean>,
    IsCurrent: Fusion.UsedAs<boolean>,
    IsAvailable: Fusion.UsedAs<boolean>,
    IsNavigating: Fusion.UsedAs<boolean>,
    IsNext: Fusion.UsedAs<boolean>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(48, 48),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center
}
const HIDDEN_REWARDS = {
    ExpeditionPayloadEXP = true,
    PlayerEXP = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local nodeType = scope:KeyOf(props.Node, "Node")
    local rewards = scope:KeyOf(props.Node, "Rewards")

    local nodeInfo = scope:Computed(function(use, scope: typeof(scope))
        local nodeType = use(nodeType)
        return Dependencies.Information.Expeditions:GetNodeInfo(nodeType)
    end)
    local mergedRewards = scope:MergedRewards(scope:Computed(function(use)
        local rewards = use(rewards) or {}
        local output = {}

        for _, rewardEntry in rewards do
            if HIDDEN_REWARDS[rewardEntry.Asset] then
                continue
            end
            table.insert(output, rewardEntry)
        end
        return output
    end))
    local sortedRewards = scope:AssetSorter({
        Assets = mergedRewards,
        Sorter = "Rewards"
    })

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local nodeGradient = scope:KeyOf(nodeInfo, "Gradient")
    local gradient = scope:Computed(function(use)
        if use(props.IsCurrent) then
            return use(nodeGradient)
        end
        if use(props.IsGoal) then
            return Constants.GamemodeGradients.Expedition
        end
        if use(props.IsNext) then
            return Colors.Gradients.White
        end
        if use(props.IsAvailable) then
            return Colors.Gradients.Grey
        end
        return Colors.Gradients.DarkGrey
    end)

    return scope:StyledBlock(Utils.merge(props, {
        Interactable = props.IsAvailable,

        Content = {
            props.Content,

            Icon = scope:Icon_26px({
                Size = scope:Spring(
                    scope:Computed(function(use)
                        if use(props.IsCurrent) then
                            return UDim2.fromOffset(44, 44)
                        end
                        return UDim2.fromOffset(36, 36)
                    end),
                    Constants.Spring.Speed,
                    Constants.Spring.Damping
                ),
                Icon = scope:KeyOf(nodeInfo, "Icon"),
                ImageGradient = gradient,

                [Children] = scope:New "UIScale" {
                    Scale = scope:Lerp(1, 1.5, buttonStates.Spring)
                }
            })
        },
        Styling = {
            props.Styling,

            Current = scope:Computed(function(use, scope: typeof(scope))
                if use(props.IsCurrent) then
                    local intro = scope:Intro(12, 0.5)
                    local osClock = scope:OsClock(false)

                    return {
                        scope:WheelDecal({
                            Size = scope:Lerp(UDim2.new(), UDim2.fromOffset(96, 96), intro),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Rotation = scope:Computed(function(use)
                                local osClock = use(osClock)
                                return osClock % 1 / 8 * 360
                            end),
                            ImageTransparency = scope:Lerp(1, 0, intro),
                            ImageGradient = gradient,

                            [Children] = scope:New "UIScale" {
                                Scale = scope:Lerp(1, 1.25, buttonStates.Spring)
                            }
                        })
                    }
                end
            end),

            button:set(scope:ButtonBase(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,
                ZIndex = -10,

                [Keys.Tooltip] = function(scope: Fusion.Scope)
                    local scope = innerScope(scope, Fusion, State, Components)

                    return scope:NodeTooltip({
                        Node = props.Node
                    })
                end
            })))
        },
        Overlay = {
            props.Overlay,

            Modifiers = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.IsAvailable) then
                    return
                end

                local _modifiers = scope:KeyOf(props.Node, "Modifiers")
                local resistances = scope:KeyOf(props.Node, "Resistances")
                local _orderedResistances = scope:OrderedKeys(resistances)

                return scope:Container({
                    Constructor = function(scope: typeof(scope), content: Fusion.Child)
                        return scope:BlackBlock({
                            Position = UDim2.new(0.5, 0, 1, 0),
                            AnchorPoint = Vector2.new(0.5, 0),
                            FillDirection = Enum.FillDirection.Horizontal,
                            CornerRadius = UDim.new(1, 0),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 8),
                                    PaddingRight = UDim.new(0, 8),
                                    PaddingTop = UDim.new(0, 4),
                                    PaddingBottom = UDim.new(0, 4)
                                },
                                content
                            }
                        })
                    end,
                    Content = {
                        -- Modifiers = scope:ForPairs(scope:StableKeys(modifiers),
                        -- function(use, scope: typeof(scope), index: number) local
                        -- modifier = scope:KeyOf(modifiers, index)

                        --  return modifier, scope:EnemyModifierIcon { Size =
                        --  UDim2.fromOffset(24, 24), Modifier = modifier, Gradient =
                        --  gradient, HasTooltip = true, LayoutOrder = index, } end),
                        Resistances = scope:ForPairs(
                            scope:StableKeys(resistances),
                            function(use, scope: typeof(scope), resistance: string)
                                local value = scope:KeyOf(resistances, resistance)

                                return resistance,
                                    scope:EnemyResistanceIcon({
                                        Size = UDim2.fromOffset(24, 24),
                                        ResistanceType = resistance,
                                        ResistanceAmount = value,
                                        HasTooltip = true,
                                        IsSimple = true,
                                        LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                            local value = use(value) or 100
                                            return 10000 - value
                                        end)
                                    })
                            end
                        )
                    }
                })
            end),
            Rewards = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.IsAvailable) then
                    return
                end

                return scope:Container({
                    Constructor = function(scope: typeof(scope), content: Fusion.Child)
                        return scope:BlackBlock({
                            Position = UDim2.new(0.5, 0, 0, 0),
                            AnchorPoint = Vector2.new(0.5, 1),
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 4),
                            Wraps = true,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 6),
                                    PaddingRight = UDim.new(0, 6),
                                    PaddingTop = UDim.new(0, 6),
                                    PaddingBottom = UDim.new(0, 6)
                                },
                                content
                            }
                        })
                    end,
                    Content = scope:ForPairs(
                        scope:StableKeys(sortedRewards),
                        function(use, scope: typeof(scope), index: number)
                            local sortedIndex = scope:KeyOf(sortedRewards, index)

                            return index,
                                scope:RewardSlot({
                                    Size = UDim2.fromOffset(56, 56),
                                    RewardEntry = scope:KeyOf(mergedRewards, sortedIndex),
                                    DisplayType = "Textless",
                                    Disabled = scope:Not(props.IsNavigating, props.IsCurrent),
                                    LayoutOrder = index,

                                    [Children] = scope:New "UIScale" {
                                        Scale = 36 / 56
                                    }
                                })
                        end
                    )
                })
            end)
        }
    }))
end
