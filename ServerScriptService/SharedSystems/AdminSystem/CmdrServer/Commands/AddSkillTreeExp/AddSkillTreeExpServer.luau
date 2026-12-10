--[[

AddSkillTreeExpServer

Server half of AddSkillTreeExp.

--]]

const Nodes = require("@game/ReplicatedStorage/Nodes")

return function(_context, player: Player, treeId: string, amount: number): string
    const newExp = Nodes.SKILL_TREE_ADD_EXP:InvokeSelf(player, treeId, amount)
    if newExp == nil then
        return `{player.Name}'s data isn't loaded yet`
    end
    return `{player.Name} now has {newExp} {treeId} XP`
end
