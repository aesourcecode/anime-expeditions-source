--[[

TreeEffects

Tree id -> the class that runs its nodes in game. Trees without one use BaseTreeEffects,
which doesn't do anything. To add one, make a module here that extends BaseTreeEffects and
add it to CLASSES.

--]]

const BaseTreeEffects = require("@self/BaseTreeEffects")
const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
const t = require("@packages/t")

export type EffectsClass = {
    new: (context: BaseTreeEffects.Context) -> BaseTreeEffects.Class,
    NodeEffects: { [string]: BaseTreeEffects.NodeEffect }
}

const CLASSES: { [string]: EffectsClass } = {
    Rift = require("@self/Rift")
}

-- Catch renamed nodes at startup
for treeId, class in CLASSES do
    const tree = SkillTrees.getTree(treeId)
    assert(tree, `TreeEffects has a class for unknown skill tree {treeId}`)
    for nodeId in class.NodeEffects do
        assert(tree.Nodes[nodeId], `TreeEffects.{treeId} has an effect for unknown node {nodeId}`)
    end
end

const TreeEffects = {}

function TreeEffects.getClass(treeId: string): EffectsClass
    assert(t.string(treeId))
    return CLASSES[treeId] or BaseTreeEffects :: any
end

return table.freeze(TreeEffects)
