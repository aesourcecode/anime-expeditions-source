-- The selected node, laid out like the research lab's selected upgrade: the node's
-- tooltip with the actions under it
const Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
const Fusion = require("@packages/Fusion")
const Images = require("@game/ReplicatedStorage/FusionPackage/Images")
const Rules = require("@game/ReplicatedStorage/Shared/Information/SkillTrees/Rules")
const State = require("@game/ReplicatedStorage/FusionPackage/State")
const Children = Fusion.Children
const OnEvent = Fusion.OnEvent
const innerScope = Fusion.innerScope

const Components = {
    PrimaryButton = require("@game/ReplicatedStorage/FusionPackage/Components/Base/PrimaryButton"),
    NodeTooltip = require("./NodeTooltip")
}

export type Properties = {
    Tree: Rules.Tree,
    TreeState: Fusion.UsedAs<Rules.TreeState>,
    NodeId: string,
    ModeName: string,
    Gradient: ColorSequence,
    OnPurchase: (nodeId: string) -> (),
    OnToggleNode: (nodeId: string, disabled: boolean) -> ()
}

return function(outerScope: Fusion.Scope, props: Properties)
    const scope = innerScope(outerScope, Fusion, State, Components)
    const tree = props.Tree
    const nodeId = props.NodeId

    const tooltip = scope:NodeTooltip({
        Tree = tree,
        TreeState = props.TreeState,
        NodeId = nodeId,
        ModeName = props.ModeName,
        Gradient = props.Gradient,
        UIScale = 1
    })

    return scope:Computed(function(use, scope: typeof(scope))
        const state = use(props.TreeState)
        const level = Rules.getLevel(state, nodeId)
        const cost = Rules.getNextCost(tree, state, nodeId)
        const unlocked = Rules.isUnlocked(tree, state, nodeId)
        const owned = level > 0
        const disabled = owned and state.DisabledNodes[nodeId] == true
        const chosenNode = Rules.getChosenNode(tree, state, nodeId)
        const canBuy = Rules.canPurchase(tree, state, nodeId)

        const children: { [string]: any } = {
            Tooltip = tooltip,
            Unlock = scope:PrimaryButton({
                Size = UDim2.fromOffset(0, 64),
                Text = if not cost
                    then "Max Level"
                    elseif chosenNode then "Path Locked"
                    elseif not unlocked then "Node Locked"
                    elseif owned then "Unlock Next Level"
                    else "Unlock Node",
                TextSize = 24,
                Gradient = Colors.Gradients.Green,
                Disabled = not canBuy,
                LayoutOrder = 2,

                [OnEvent("Activated")] = function()
                    if canBuy then
                        props.OnPurchase(nodeId)
                    end
                end,

                [Children] = scope:New "UIFlexItem" {
                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                }
            })
        }
        if owned then
            children.Power = scope:PrimaryButton({
                Size = UDim2.fromOffset(0, 64),
                Text = if disabled then "Turn Node On" else "Turn Node Off",
                Icon = if disabled then Images.Icons_26px.Check else Images.Icons_26px.Blocked,
                TextSize = 24,
                Gradient = if disabled then Colors.Gradients.Green else Colors.Gradients.Red,
                LayoutOrder = 3,

                [OnEvent("Activated")] = function()
                    props.OnToggleNode(nodeId, not disabled)
                end,

                [Children] = scope:New "UIFlexItem" {
                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                }
            })
        end
        return children
    end)
end
