--[[

Rules

Shared skill tree logic, used by the server and the UI.

--]]

const t = require("@packages/t")

export type Values = { [string]: any }

export type NodeLevel = {
    Cost: number,
    Values: Values?
}

export type Node = {
    Name: string,
    Description: string,
    Branch: string,
    Parents: { string },
    Levels: { NodeLevel }
}

export type Branch = {
    Name: string,
    Order: number
}

-- A setting the player can save on a tree, only while they own Node. UnitList is a list
-- of their unit ids
export type Option = {
    Kind: "UnitList",
    Node: string,
    MaxItems: number
}

export type Tree = {
    Id: string,
    Name: string,
    Gamemode: string,
    Order: number,
    Branches: { [string]: Branch },
    Nodes: { [string]: Node },
    Options: { [string]: Option }?,
    Choices: { [string]: { string } }?,
    -- Extra numbers the tree's effects use that aren't per level
    Tuning: { [string]: any }?
}

-- SkillTreeData[TreeId], any field can be missing
export type SavedTree = {
    Exp: number?,
    Spent: number?,
    Nodes: { [string]: number }?,
    DisabledNodes: { [string]: boolean }?,
    Disabled: boolean?,
    Options: { [string]: any }?
}

export type TreeState = {
    Exp: number,
    Spent: number,
    Nodes: { [string]: number },
    DisabledNodes: { [string]: boolean },
    Disabled: boolean,
    Options: { [string]: any }
}

export type Reason =
    "UnknownNode"
    | "MaxLevel"
    | "Locked"
    | "ChoiceTaken"
    | "NotEnoughExp"
    | "NotOwned"
    | "UnknownOption"
    | "InvalidOption"

const EMPTY = table.freeze({})
const MAX_ID_LENGTH = 64

const REASON_MESSAGES: { [Reason]: string } = table.freeze({
    UnknownNode = "That node doesn't exist!",
    MaxLevel = "You've already maxed this node!",
    Locked = "Unlock a connected node first!",
    ChoiceTaken = "You already picked another option for this choice!",
    NotEnoughExp = "You don't have enough XP for that!",
    NotOwned = "You don't own that node!",
    UnknownOption = "That setting doesn't exist!",
    InvalidOption = "That setting isn't valid!"
})

const LEVEL_CHECK = t.strictInterface({
    Cost = t.numberMin(0),
    Values = t.optional(t.map(t.string, t.any))
})

const NODE_CHECK = t.strictInterface({
    Name = t.string,
    Description = t.string,
    Branch = t.string,
    Parents = t.array(t.string),
    Levels = t.array(LEVEL_CHECK)
})

const TREE_CHECK = t.strictInterface({
    Id = t.string,
    Name = t.string,
    Gamemode = t.string,
    Order = t.number,
    Branches = t.map(t.string, t.strictInterface({ Name = t.string, Order = t.number })),
    Nodes = t.map(t.string, NODE_CHECK),
    Options = t.optional(t.map(
        t.string,
        t.strictInterface({
            Kind = t.literal("UnitList"),
            Node = t.string,
            MaxItems = t.integer
        })
    )),
    Choices = t.optional(t.map(t.string, t.array(t.string))),
    Tuning = t.optional(t.table)
})

const ID_CHECK = t.intersection(t.string, function(value: string): (boolean, string?)
    return #value > 0 and #value <= MAX_ID_LENGTH, "bad id length"
end)
const ID_LIST_CHECK = t.array(ID_CHECK)

const Rules = {}

Rules.ReasonMessages = REASON_MESSAGES

-- Errors on bad configs so balancing typos show up at startup
function Rules.validateTree(tree: Tree)
    const ok, problem = TREE_CHECK(tree)
    assert(ok, `Skill tree {tostring(tree and tree.Id)} is malformed: {problem}`)

    const reached: { [string]: boolean } = {}
    const queue: { string } = {}
    for nodeId, node in tree.Nodes do
        assert(#node.Levels > 0, `{tree.Id}.{nodeId} needs at least one level`)
        assert(tree.Branches[node.Branch], `{tree.Id}.{nodeId} uses unknown branch {node.Branch}`)
        for _, parentId in node.Parents do
            assert(parentId ~= nodeId, `{tree.Id}.{nodeId} lists itself as a parent`)
            assert(tree.Nodes[parentId], `{tree.Id}.{nodeId} connects from unknown node {parentId}`)
        end
        for index, level in node.Levels do
            assert(level.Cost < math.huge, `{tree.Id}.{nodeId} level {index} has an infinite cost`)
            const values = level.Values or EMPTY
            for key in string.gmatch(node.Description, "{(%w+)}") do
                assert(values[key] ~= nil, `{tree.Id}.{nodeId} level {index} is missing {key} for its description`)
            end
        end
        if #node.Parents == 0 then
            reached[nodeId] = true
            table.insert(queue, nodeId)
        end
    end
    assert(#queue > 0, `{tree.Id} has no starting node (a node with no parents)`)

    for key, option in tree.Options or EMPTY do
        assert(tree.Nodes[option.Node], `{tree.Id} option {key} needs unknown node {option.Node}`)
        assert(option.MaxItems > 0, `{tree.Id} option {key} needs MaxItems above 0`)
    end

    const choiceOf: { [string]: string } = {}
    for choiceId, nodeIds in tree.Choices or EMPTY do
        assert(#nodeIds >= 2, `{tree.Id} choice {choiceId} needs at least two nodes`)
        for _, nodeId in nodeIds do
            assert(tree.Nodes[nodeId], `{tree.Id} choice {choiceId} uses unknown node {nodeId}`)
            assert(not choiceOf[nodeId], `{tree.Id}.{nodeId} is in choices {choiceOf[nodeId]} and {choiceId}`)
            choiceOf[nodeId] = choiceId
        end
        for _, nodeId in nodeIds do
            for _, parentId in tree.Nodes[nodeId].Parents do
                assert(
                    choiceOf[parentId] ~= choiceId,
                    `{tree.Id}.{nodeId} can't connect from {parentId}, they're the same choice`
                )
            end
        end
    end

    -- every node has to be buyable from a starting node
    while #queue > 0 do
        const parentId = table.remove(queue) :: string
        for nodeId, node in tree.Nodes do
            if not reached[nodeId] and table.find(node.Parents, parentId) then
                reached[nodeId] = true
                table.insert(queue, nodeId)
            end
        end
    end
    for nodeId in tree.Nodes do
        assert(reached[nodeId], `{tree.Id}.{nodeId} can't be reached from a starting node`)
    end
end

function Rules.freezeTree(tree: Tree): Tree
    local function deepFreeze(value: any)
        if type(value) ~= "table" or table.isfrozen(value) then
            return
        end
        for _, child in value do
            deepFreeze(child)
        end
        table.freeze(value)
    end
    deepFreeze(tree)
    return tree
end

function Rules.getTreeState(saved: SavedTree?): TreeState
    assert(t.optional(t.table)(saved))

    const data: SavedTree = saved or EMPTY
    return {
        Exp = data.Exp or 0,
        Spent = data.Spent or 0,
        Nodes = data.Nodes or EMPTY,
        DisabledNodes = data.DisabledNodes or EMPTY,
        Disabled = data.Disabled == true,
        Options = data.Options or EMPTY
    }
end

function Rules.getLevel(state: TreeState, nodeId: string): number
    return state.Nodes[nodeId] or 0
end

function Rules.getMaxLevel(tree: Tree, nodeId: string): number
    const node = tree.Nodes[nodeId]
    return if node then #node.Levels else 0
end

-- Unlocked if any parent is owned, nodes with no parents are always unlocked
function Rules.isUnlocked(tree: Tree, state: TreeState, nodeId: string): boolean
    const node = tree.Nodes[nodeId]
    if not node then
        return false
    end
    if #node.Parents == 0 then
        return true
    end
    for _, parentId in node.Parents do
        if Rules.getLevel(state, parentId) > 0 then
            return true
        end
    end
    return false
end

-- Disabled nodes still count so players can't swap sides
function Rules.getChosenNode(tree: Tree, state: TreeState, nodeId: string): string?
    for _, nodeIds in tree.Choices or EMPTY do
        if not table.find(nodeIds, nodeId) then
            continue
        end
        for _, otherId in nodeIds do
            if otherId ~= nodeId and Rules.getLevel(state, otherId) > 0 then
                return otherId
            end
        end
        return nil
    end
    return nil
end

function Rules.getNextCost(tree: Tree, state: TreeState, nodeId: string): number?
    const node = tree.Nodes[nodeId]
    if not node then
        return nil
    end
    const nextLevel = node.Levels[Rules.getLevel(state, nodeId) + 1]
    return nextLevel and nextLevel.Cost
end

function Rules.canPurchase(tree: Tree, state: TreeState, nodeId: string): (boolean, Reason?)
    assert(t.table(tree))
    assert(t.table(state))
    assert(t.string(nodeId))

    if not tree.Nodes[nodeId] then
        return false, "UnknownNode"
    end
    const cost = Rules.getNextCost(tree, state, nodeId)
    if not cost then
        return false, "MaxLevel"
    end
    if Rules.getChosenNode(tree, state, nodeId) then
        return false, "ChoiceTaken"
    end
    if not Rules.isUnlocked(tree, state, nodeId) then
        return false, "Locked"
    end
    if state.Exp < cost then
        return false, "NotEnoughExp"
    end
    return true
end

function Rules.canSetNodeDisabled(tree: Tree, state: TreeState, nodeId: string): (boolean, Reason?)
    if not tree.Nodes[nodeId] then
        return false, "UnknownNode"
    end
    if Rules.getLevel(state, nodeId) == 0 then
        return false, "NotOwned"
    end
    return true
end

-- value comes from the client, so check everything. An empty list clears the setting
function Rules.canSetOption(tree: Tree, state: TreeState, key: string, value: unknown): (boolean, Reason?)
    const option = tree.Options and tree.Options[key]
    if not option then
        return false, "UnknownOption"
    end
    if Rules.getLevel(state, option.Node) == 0 then
        return false, "NotOwned"
    end
    if not ID_LIST_CHECK(value) then
        return false, "InvalidOption"
    end
    const list = value :: { string }
    if #list > option.MaxItems then
        return false, "InvalidOption"
    end
    const seen = {}
    for _, id in list do
        if seen[id] then
            return false, "InvalidOption"
        end
        seen[id] = true
    end
    return true
end

-- NodeId -> level for owned nodes that aren't disabled (empty if the tree is off)
function Rules.getActiveNodes(tree: Tree, state: TreeState): { [string]: number }
    const active = {}
    if state.Disabled then
        return active
    end
    for nodeId, level in state.Nodes do
        const node = tree.Nodes[nodeId]
        if not node or level <= 0 or state.DisabledNodes[nodeId] then
            continue
        end
        active[nodeId] = math.min(level, #node.Levels)
    end
    return active
end

-- Values for a level, unowned nodes use level 1 so the UI can preview them
function Rules.getValues(tree: Tree, nodeId: string, level: number?): Values
    const node = tree.Nodes[nodeId]
    if not node then
        return EMPTY
    end
    const index = math.clamp(level or 1, 1, #node.Levels)
    return node.Levels[index].Values or EMPTY
end

const function formatValue(value: any): string
    if type(value) == "table" then
        const parts = {}
        for _, entry in value do
            table.insert(parts, tostring(entry))
        end
        return table.concat(parts, ", ")
    end
    return tostring(value)
end

-- Fills {Key} in the description with that level's values
function Rules.formatDescription(tree: Tree, nodeId: string, level: number?): string
    const node = tree.Nodes[nodeId]
    if not node then
        return ""
    end
    const values = Rules.getValues(tree, nodeId, level)
    return (
        string.gsub(node.Description, "{(%w+)}", function(key: string): string
            const value = values[key]
            return if value == nil then `\{{key}}` else formatValue(value)
        end)
    )
end

return table.freeze(Rules)
