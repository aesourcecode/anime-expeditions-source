--[[

SkillTreeProfile

Reads and writes a player's SkillTreeData through their PlayerClass.

--]]

const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
const t = require("@packages/t")

const Rules = SkillTrees.Rules
const DATA_KEY = "SkillTreeData"

-- Only what we need from PlayerClass, tests pass a fake
export type ProfileOwner = {
    Get: (self: any, path: { string }) -> any,
    ReconcileSet: (self: any, path: { string }, value: any) -> ()
}

const OWNER_CHECK = t.interface({
    Get = t.callback,
    ReconcileSet = t.callback
})

const SkillTreeProfile = {}

const function getTreeOrError(treeId: string): SkillTrees.Tree
    const tree = SkillTrees.getTree(treeId)
    assert(tree, `Unknown skill tree {treeId}`)
    return tree
end

const function set(owner: ProfileOwner, treeId: string, path: { string }, value: any)
    owner:ReconcileSet({ DATA_KEY, treeId, table.unpack(path) }, value)
end

-- Writes the whole tree in one go so the client never sees half a purchase
const function setTree(owner: ProfileOwner, treeId: string, state: SkillTrees.TreeState)
    owner:ReconcileSet({ DATA_KEY, treeId }, {
        Exp = state.Exp,
        Spent = state.Spent,
        Nodes = state.Nodes,
        DisabledNodes = state.DisabledNodes,
        Disabled = if state.Disabled then true else nil,
        Options = if next(state.Options) then table.clone(state.Options) else nil
    })
end

function SkillTreeProfile.getTreeState(owner: ProfileOwner, treeId: string): SkillTrees.TreeState
    assert(OWNER_CHECK(owner))
    assert(t.string(treeId))

    return Rules.getTreeState(owner:Get({ DATA_KEY, treeId }))
end

function SkillTreeProfile.getExp(owner: ProfileOwner, treeId: string): number
    return SkillTreeProfile.getTreeState(owner, treeId).Exp
end

-- Negative amounts take XP away, never goes below 0. Returns the new total
function SkillTreeProfile.addExp(owner: ProfileOwner, treeId: string, amount: number): number
    assert(OWNER_CHECK(owner))
    assert(t.string(treeId))
    assert(t.integer(amount))
    getTreeOrError(treeId)

    const newExp = math.max(0, SkillTreeProfile.getExp(owner, treeId) + amount)
    set(owner, treeId, { "Exp" }, newExp)
    return newExp
end

function SkillTreeProfile.purchaseNode(
    owner: ProfileOwner,
    treeId: string,
    nodeId: string
): (boolean, SkillTrees.Reason?)
    assert(OWNER_CHECK(owner))
    assert(t.string(treeId))
    assert(t.string(nodeId))

    const tree = getTreeOrError(treeId)
    const state = SkillTreeProfile.getTreeState(owner, treeId)
    const allowed, reason = Rules.canPurchase(tree, state, nodeId)
    if not allowed then
        return false, reason
    end

    const cost = Rules.getNextCost(tree, state, nodeId) :: number
    const nodes = table.clone(state.Nodes)
    nodes[nodeId] = Rules.getLevel(state, nodeId) + 1

    setTree(owner, treeId, {
        Exp = state.Exp - cost,
        Spent = state.Spent + cost,
        Nodes = nodes,
        DisabledNodes = table.clone(state.DisabledNodes),
        Disabled = state.Disabled,
        Options = state.Options
    })
    return true
end

-- Disabled nodes stay owned, they just don't apply in game
function SkillTreeProfile.setNodeDisabled(
    owner: ProfileOwner,
    treeId: string,
    nodeId: string,
    disabled: boolean
): (boolean, SkillTrees.Reason?)
    assert(OWNER_CHECK(owner))
    assert(t.string(treeId))
    assert(t.string(nodeId))
    assert(t.boolean(disabled))

    const tree = getTreeOrError(treeId)
    const state = SkillTreeProfile.getTreeState(owner, treeId)
    const allowed, reason = Rules.canSetNodeDisabled(tree, state, nodeId)
    if not allowed then
        return false, reason
    end

    if (state.DisabledNodes[nodeId] == true) ~= disabled then
        set(owner, treeId, { "DisabledNodes", nodeId }, if disabled then true else nil)
    end
    return true
end

function SkillTreeProfile.setTreeDisabled(owner: ProfileOwner, treeId: string, disabled: boolean)
    assert(OWNER_CHECK(owner))
    assert(t.string(treeId))
    assert(t.boolean(disabled))
    getTreeOrError(treeId)

    if SkillTreeProfile.getTreeState(owner, treeId).Disabled ~= disabled then
        set(owner, treeId, { "Disabled" }, if disabled then true else nil)
    end
end

-- Not hooked up to anything yet, here for when we add resets. Returns XP refunded
function SkillTreeProfile.refundTree(owner: ProfileOwner, treeId: string): number
    assert(OWNER_CHECK(owner))
    assert(t.string(treeId))
    getTreeOrError(treeId)

    const state = SkillTreeProfile.getTreeState(owner, treeId)
    setTree(owner, treeId, {
        Exp = state.Exp + state.Spent,
        Spent = 0,
        Nodes = {},
        DisabledNodes = {},
        Disabled = state.Disabled,
        Options = state.Options
    })
    return state.Spent
end

-- Saves a tree setting like the Rift favored priority list. value is from the client,
-- Rules checks it. An empty list clears it
function SkillTreeProfile.setOption(
    owner: ProfileOwner,
    treeId: string,
    key: string,
    value: unknown
): (boolean, SkillTrees.Reason?)
    assert(OWNER_CHECK(owner))
    assert(t.string(treeId))
    assert(t.string(key))

    const tree = getTreeOrError(treeId)
    const state = SkillTreeProfile.getTreeState(owner, treeId)
    const allowed, reason = Rules.canSetOption(tree, state, key, value)
    if not allowed then
        return false, reason
    end

    const list = value :: { string }
    set(owner, treeId, { "Options", key }, if #list > 0 then table.clone(list) else nil)
    return true
end

-- NodeId -> level for the nodes a game should apply
function SkillTreeProfile.getActiveNodes(owner: ProfileOwner, treeId: string): { [string]: number }
    assert(OWNER_CHECK(owner))
    assert(t.string(treeId))

    const tree = getTreeOrError(treeId)
    return Rules.getActiveNodes(tree, SkillTreeProfile.getTreeState(owner, treeId))
end

return table.freeze(SkillTreeProfile)
