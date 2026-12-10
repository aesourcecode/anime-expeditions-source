--[[

SkillTreeServer.legacy

Handles the skill tree requests and starts SkillTreeRuntime.

Requests return (success, reason, message). reason is from Rules (nil for bad args) and
message can be shown to the player.

--]]

const Nodes = require("@game/ReplicatedStorage/Nodes")
const PlayerClasses = require("@game/ServerStorage/Modules/PlayerClasses")
const SkillTreeProfile = require("./SkillTreeProfile")
const SkillTreeRuntime = require("./SkillTreeRuntime")
const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
const t = require("@packages/t")

const LOADING_MESSAGE = "Your data is still loading!"
const INVALID_MESSAGE = "That skill tree node doesn't exist!"

const function isTreeId(value: unknown): boolean
    return t.string(value) and SkillTrees.getTree(value :: string) ~= nil
end

const function fail(reason: SkillTrees.Reason?, message: string?): (boolean, SkillTrees.Reason?, string?)
    return false, reason, message or (reason and SkillTrees.Rules.ReasonMessages[reason])
end

const function respond(success: boolean, reason: SkillTrees.Reason?): (boolean, SkillTrees.Reason?, string?)
    if success then
        return true
    end
    return fail(reason)
end

Nodes.SKILL_TREE_PURCHASE_NODE:HandleRequest(function(player: Player, treeId: unknown, nodeId: unknown)
    const playerClass = PlayerClasses[player]
    if not playerClass then
        return fail(nil, LOADING_MESSAGE)
    end
    if not isTreeId(treeId) or not t.string(nodeId) then
        return fail(nil, INVALID_MESSAGE)
    end
    return respond(SkillTreeProfile.purchaseNode(playerClass, treeId :: string, nodeId :: string))
end)

Nodes.SKILL_TREE_SET_NODE_DISABLED:HandleRequest(function(
    player: Player,
    treeId: unknown,
    nodeId: unknown,
    disabled: unknown
)
    const playerClass = PlayerClasses[player]
    if not playerClass then
        return fail(nil, LOADING_MESSAGE)
    end
    if not isTreeId(treeId) or not t.string(nodeId) or not t.boolean(disabled) then
        return fail(nil, INVALID_MESSAGE)
    end
    return respond(
        SkillTreeProfile.setNodeDisabled(playerClass, treeId :: string, nodeId :: string, disabled :: boolean)
    )
end)

Nodes.SKILL_TREE_SET_TREE_DISABLED:HandleRequest(function(player: Player, treeId: unknown, disabled: unknown)
    const playerClass = PlayerClasses[player]
    if not playerClass then
        return fail(nil, LOADING_MESSAGE)
    end
    if not isTreeId(treeId) or not t.boolean(disabled) then
        return fail(nil, INVALID_MESSAGE)
    end
    SkillTreeProfile.setTreeDisabled(playerClass, treeId :: string, disabled :: boolean)
    return true
end)

-- For the Rift favored priority: (treeId, "FavoredPriority", { unitId, ... })
Nodes.SKILL_TREE_SET_OPTION:HandleRequest(function(player: Player, treeId: unknown, key: unknown, value: unknown)
    const playerClass = PlayerClasses[player]
    if not playerClass then
        return fail(nil, LOADING_MESSAGE)
    end
    if not isTreeId(treeId) or not t.string(key) then
        return fail("UnknownOption")
    end
    return respond(SkillTreeProfile.setOption(playerClass, treeId :: string, key :: string, value))
end)

-- Server only, returns the new XP or nil if their data isn't loaded
Nodes.SKILL_TREE_ADD_EXP:IgnoreClient()
Nodes.SKILL_TREE_ADD_EXP:Connect(function(player: Player, treeId: string, amount: number): number?
    const playerClass = PlayerClasses[player]
    if not playerClass or not isTreeId(treeId) or not t.number(amount) then
        return nil
    end
    -- rewards with multipliers can give decimals
    const rounded = math.round(amount)
    if not t.integer(rounded) then
        return nil
    end
    return SkillTreeProfile.addExp(playerClass, treeId, rounded)
end)

SkillTreeRuntime.init()

script.Destroying:Connect(SkillTreeRuntime.destroy)
