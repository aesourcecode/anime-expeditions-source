const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
const PlayerClasses = require("@game/ServerStorage/Modules/PlayerClasses")
const SkillTreeProfile = require("@game/ServerScriptService/SharedSystems/SkillTreeSystem/SkillTreeProfile")

const Rules = SkillTrees.Rules

return function(_context, player: Player, treeId: string, nodeId: string, maxOut: boolean?): string
    const playerClass = PlayerClasses[player]
    if not playerClass then
        return `{player.Name}'s data isn't loaded yet`
    end

    const tree = SkillTrees.getTree(treeId)
    if not tree then
        return `Unknown skill tree {treeId}`
    end
    if not tree.Nodes[nodeId] then
        return `Unknown {treeId} node {nodeId}`
    end

    const shouldMaxOut = if maxOut == nil then true else maxOut
    local purchased = 0

    while true do
        local state = SkillTreeProfile.getTreeState(playerClass, treeId)
        local cost = Rules.getNextCost(tree, state, nodeId)
        if not cost then
            break
        end

        if state.Exp < cost then
            SkillTreeProfile.addExp(playerClass, treeId, cost - state.Exp)
        end

        local ok, reason = SkillTreeProfile.purchaseNode(playerClass, treeId, nodeId)
        if not ok then
            local message = reason and Rules.ReasonMessages[reason] or "Purchase failed"
            if purchased > 0 then
                return `Bought {purchased} level(s) of {treeId}.{nodeId}, then stopped: {message}`
            end
            return `{treeId}.{nodeId}: {message}`
        end

        purchased += 1
        if not shouldMaxOut then
            break
        end
    end

    if purchased == 0 then
        return `{treeId}.{nodeId} is already maxed for {player.Name}`
    end
    return `Bought {purchased} level(s) of {treeId}.{nodeId} for {player.Name}`
end
