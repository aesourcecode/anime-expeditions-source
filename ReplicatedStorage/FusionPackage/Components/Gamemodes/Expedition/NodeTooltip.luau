local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseTooltip = require(Package.Components.Tooltips.Base)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    Container = require(Package.Components.Base.Container),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    EnemyResistanceIcon = require(Package.Components.Icons.EnemyResistance),
    EnemyModifierIcon = require(Package.Components.Icons.EnemyModifier),
    MergedRewards = require(Package.Components.Processors.MergedRewards),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets)
}

export type Properties = BaseTooltip.Properties & {
    Node: Fusion.UsedAs<{}>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(360, 0),
    AutomaticSize = Enum.AutomaticSize.Y
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local nodeType = scope:KeyOf(props.Node, "Node")
    local rewards = scope:KeyOf(props.Node, "Rewards")
    local mergedRewards = scope:MergedRewards(rewards)
    local sortedRewards = scope:AssetSorter({
        Assets = mergedRewards,
        Sorter = "Rewards"
    })
    local modifiers = scope:KeyOf(props.Node, "Modifiers")
    local resistances = scope:KeyOf(props.Node, "Resistances")
    local _orderedResistances = scope:OrderedKeys(resistances)

    local nodeInfo = scope:Computed(function(use, scope: typeof(scope))
        local nodeType = use(nodeType)
        return Dependencies.Information.Expeditions:GetNodeInfo(nodeType)
    end)

    -- Styling
    local gradient = scope:Fallback(scope:KeyOf(nodeInfo, "Gradient"), Colors.Gradients.BrightBlue)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = scope:KeyOf(nodeInfo, "Name"),
        Subtitle = "Expedition Node",
        SubtitleGradient = gradient,
        Gradient = gradient,
        Description = scope:KeyOf(nodeInfo, "Description"),

        Content = {
            Modifiers = scope:Container({
                Constructor = function(scope: typeof(scope), content: Fusion.Child)
                    return scope:Block({
                        Name = "Modifiers:",
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "Modifiers:",
                                TextGradient = gradient,
                                TextSize = 18,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextXAlignment = Enum.TextXAlignment.Left
                            }),
                            scope:BlackBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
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
                        }
                    })
                end,
                Content = {
                    Modifiers = scope:ForPairs(
                        scope:StableKeys(modifiers),
                        function(use, scope: typeof(scope), index: number)
                            local modifier = scope:KeyOf(modifiers, index)

                            return modifier,
                                scope:EnemyModifierIcon({
                                    Modifier = modifier,
                                    Gradient = gradient,
                                    HasTooltip = true,
                                    LayoutOrder = index
                                })
                        end
                    ),
                    Resistances = scope:ForPairs(
                        scope:StableKeys(resistances),
                        function(use, scope: typeof(scope), resistance: string)
                            local value = scope:KeyOf(resistances, resistance)

                            return resistance,
                                scope:EnemyResistanceIcon({
                                    ResistanceType = resistance,
                                    ResistanceAmount = value,
                                    HasTooltip = true,
                                    LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                        local value = use(value) or 100
                                        return 10000 - value
                                    end)
                                })
                        end
                    )
                }
            }),
            Rewards = scope:Container({
                Constructor = function(scope: typeof(scope), content: Fusion.Child)
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 20,

                        [Children] = {
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "Rewards:",
                                TextGradient = gradient,
                                TextSize = 18,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextXAlignment = Enum.TextXAlignment.Left
                            }),
                            scope:BlackBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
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
                        }
                    })
                end,
                Content = scope:ForPairs(
                    scope:StableKeys(sortedRewards),
                    function(use, scope: typeof(scope), index: number)
                        local sortedIndex = scope:KeyOf(sortedRewards, index)

                        return index,
                            scope:RewardSlot({
                                Size = UDim2.fromOffset(80, 80),
                                RewardEntry = scope:KeyOf(mergedRewards, sortedIndex),
                                LayoutOrder = index,

                                [Children] = scope:New "UIScale" {
                                    Scale = 64 / 80
                                }
                            })
                    end
                )
            })
        }
    }))
end
