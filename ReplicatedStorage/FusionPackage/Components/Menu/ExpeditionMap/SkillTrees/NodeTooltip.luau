-- A node's tooltip in the research lab upgrade tooltip's layout: name, level,
-- description, next level and requirements. Used on hover and in the selected node's
-- panel. Built from the tooltip styling pieces rather than BaseTooltip, whose fill layout
-- leaves a tall empty gap under this content
const Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
const Fusion = require("@packages/Fusion")
const Images = require("@game/ReplicatedStorage/FusionPackage/Images")
const Rules = require("@game/ReplicatedStorage/Shared/Information/SkillTrees/Rules")
const State = require("@game/ReplicatedStorage/FusionPackage/State")
const TreeLayout = require("./TreeLayout")
const Children = Fusion.Children
const innerScope = Fusion.innerScope

const Components = {
    Block = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Block"),
    StyledTextLabel = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledTextLabel"),
    Icon_26px = require("@game/ReplicatedStorage/FusionPackage/Components/Icons/Icon_26px"),
    DarkGrayLabel = require("@game/ReplicatedStorage/FusionPackage/Components/Labels/DarkGrayLabel"),
    StyledBlock = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledBlock"),
    TooltipHeader = require("@game/ReplicatedStorage/FusionPackage/Components/Tooltips/Styling/Header"),
    TooltipBackground = require("@game/ReplicatedStorage/FusionPackage/Components/Tooltips/Styling/Background")
}

export type Properties = {
    Tree: Rules.Tree,
    TreeState: Fusion.UsedAs<Rules.TreeState>,
    NodeId: string,
    ModeName: string,
    Gradient: ColorSequence,
    UIScale: number?
}

const HEADING_FONT = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
const BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.Bold)

return function(outerScope: Fusion.Scope, props: Properties)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const tree = props.Tree
    const nodeId = props.NodeId
    const node = tree.Nodes[nodeId]
    const gradient = props.Gradient
    const maxLevel = Rules.getMaxLevel(tree, nodeId)
    const isChoice = TreeLayout.isChoiceNode(tree, nodeId)
    const level = scope:Computed(function(use)
        return Rules.getLevel(use(props.TreeState), nodeId)
    end)
    const cost = scope:Computed(function(use)
        return Rules.getNextCost(tree, use(props.TreeState), nodeId)
    end)

    const function heading(scope: typeof(scope), text: string)
        return scope:StyledTextLabel({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = text,
            TextGradient = gradient,
            TextSize = 18,
            FontFace = HEADING_FONT,
            TextXAlignment = Enum.TextXAlignment.Left
        })
    end

    const function requirement(scope: typeof(scope), label: string, text: string, met: boolean, order: number)
        return scope:DarkGrayLabel({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Label = label,
            Text = text,
            PaddingTop = UDim.new(0, 4),
            PaddingBottom = UDim.new(0, 4),
            LayoutOrder = order,

            Content = scope:Icon_26px({
                Icon = if met then Images.Icons_26px.Check else Images.Icons_26px.Close,
                ImageGradient = if met then Colors.Gradients.Green else Colors.Gradients.Red,
                LayoutOrder = 100
            })
        })
    end

    return scope:StyledBlock({
        Size = UDim2.fromOffset(360, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 8),
        CornerRadius = UDim.new(0, 16),

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 14)
            },
            Header = scope:TooltipHeader({
                Size = UDim2.fromScale(1, 0),
                Title = node.Name,
                Subtitle = scope:Computed(function(use)
                    return `Level {use(level)}/{maxLevel}`
                end),
                SubtitleGradient = gradient,
                SubtitleGradientRotation = 90,
                LayoutOrder = -100
            }),
            Description = scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use)
                    return Rules.formatDescription(tree, nodeId, math.max(use(level), 1))
                end),
                TextSize = 18,
                TextTransparency = 0.35,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = BODY_FONT,
                TextWrapped = true,
                LayoutOrder = 1
            }),
            NextDescription = scope:Computed(function(use, scope: typeof(scope))
                const current = use(level)
                if current == 0 or not use(cost) then
                    return nil
                end
                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 2),
                    LayoutOrder = 5,

                    [Children] = {
                        heading(scope, "Next Level:"),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = Rules.formatDescription(tree, nodeId, current + 1),
                            TextSize = 18,
                            TextTransparency = 0.15,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            FontFace = BODY_FONT,
                            TextWrapped = true,
                            LayoutOrder = 10
                        })
                    }
                })
            end),
            Requirements = scope:Computed(function(use, scope: typeof(scope))
                const nextCost = use(cost)
                if not nextCost then
                    return nil
                end
                const state = use(props.TreeState)
                const rows: { [string]: any } = {
                    Cost = requirement(scope, `{props.ModeName} XP`, `{nextCost}`, state.Exp >= nextCost, 1)
                }
                if not Rules.isUnlocked(tree, state, nodeId) then
                    const names = {}
                    for _, parentId in node.Parents do
                        table.insert(names, tree.Nodes[parentId].Name)
                    end
                    rows.Parents = requirement(scope, table.concat(names, " or "), "", false, 2)
                end
                if isChoice then
                    rows.Choice = requirement(scope, "Pick One", "", not Rules.getChosenNode(tree, state, nodeId), 3)
                end
                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 4),
                    LayoutOrder = 20,

                    [Children] = {
                        heading(scope, "Requirements:"),
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 4),
                            LayoutOrder = 10,

                            [Children] = rows
                        })
                    }
                })
            end)
        },
        Styling = scope:TooltipBackground({
            Gradient = gradient
        }),

        [Children] = scope:New "UIScale" {
            Scale = props.UIScale or scope:DeviceScale()
        }
    })
end
