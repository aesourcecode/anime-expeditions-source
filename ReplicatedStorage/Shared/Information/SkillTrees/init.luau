--[[

SkillTrees

All the expedition skill trees, one per gamemode. To add a tree, make a config in Trees
and add it to TREES.

Balancing: Cost is the XP price of a level and Values fill the {Key} parts of the
description. Add another entry to Levels to give a node more levels. Parents are the nodes
it connects from, owning any one of them unlocks it. Choices are groups of nodes where the
player can only own one, buying one locks the others out until the tree is reset.

Saved data is PlayerData.SkillTreeData[TreeId]. The UI buys/toggles nodes with
SKILL_TREE_PURCHASE_NODE, SKILL_TREE_SET_NODE_DISABLED and SKILL_TREE_SET_TREE_DISABLED,
and saves tree settings (like the Rift favored priority) with SKILL_TREE_SET_OPTION.

--]]

const Rules = require("@self/Rules")
const t = require("@packages/t")

export type Tree = Rules.Tree
export type Node = Rules.Node
export type TreeState = Rules.TreeState
export type SavedTree = Rules.SavedTree
export type Reason = Rules.Reason
export type Values = Rules.Values

const TREES: { Rules.Tree } = {
    require("@self/Trees/BossRush"),
    require("@self/Trees/Rift"),
    require("@self/Trees/Raid"),
    require("@self/Trees/Story"),
    require("@self/Trees/Portal")
}

const treesById: { [string]: Rules.Tree } = {}
const treesByGamemode: { [string]: Rules.Tree } = {}
const orderedIds: { string } = {}

for _, tree in TREES do
    Rules.validateTree(tree)
    Rules.freezeTree(tree)
    assert(not treesById[tree.Id], `Duplicate skill tree id {tree.Id}`)
    assert(not treesByGamemode[tree.Gamemode], `Two skill trees use the {tree.Gamemode} gamemode`)
    treesById[tree.Id] = tree
    treesByGamemode[tree.Gamemode] = tree
    table.insert(orderedIds, tree.Id)
end
table.sort(orderedIds, function(a: string, b: string): boolean
    return treesById[a].Order < treesById[b].Order
end)

const SkillTrees = {}

SkillTrees.Rules = Rules
SkillTrees.Trees = table.freeze(treesById)

function SkillTrees.getTree(treeId: string): Rules.Tree?
    assert(t.string(treeId))
    return treesById[treeId]
end

function SkillTrees.getTreeForGamemode(gamemode: string): Rules.Tree?
    assert(t.string(gamemode))
    return treesByGamemode[gamemode]
end

-- Tree ids sorted by Order
function SkillTrees.getTreeIds(): { string }
    return table.clone(orderedIds)
end

return table.freeze(SkillTrees)
