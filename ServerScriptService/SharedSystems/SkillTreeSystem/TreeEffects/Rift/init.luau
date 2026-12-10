--[[

Rift

What the Rift tree's nodes do in game. Stat nodes buff the player's units, FavoredUnits
and TreasureGoblin run their branches (the nodes under them just change how they behave).

--]]

const BaseTreeEffects = require("./BaseTreeEffects")
const FavoredUnits = require("@self/FavoredUnits")
const Information = require("@game/ReplicatedStorage/Shared/Information")
const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
const StatBuffs = require("@self/StatBuffs")
const TreasureGoblins = require("@self/TreasureGoblins")

const REWARD_SOURCE = { SourceType = "SkillTree" }

const RiftEffects = setmetatable({}, { __index = BaseTreeEffects })
RiftEffects.__index = RiftEffects

const nodeEffects: { [string]: BaseTreeEffects.NodeEffect } = {
    FavoredUnits = FavoredUnits.start,
    TreasureGoblin = TreasureGoblins.start
}
for nodeId in StatBuffs.NODES do
    nodeEffects[nodeId] = function(self, _level, values)
        StatBuffs.apply(self, nodeId, values)
    end
end
RiftEffects.NodeEffects = table.freeze(nodeEffects)

-- Catch tuning typos at startup instead of mid game
do
    const tree = SkillTrees.getTree("Rift")
    assert(tree and tree.Tuning, "Rift skill tree is missing its Tuning")
    assert(FavoredUnits.TUNING_CHECK(tree.Tuning.Favored))
    assert(TreasureGoblins.TUNING_CHECK(tree.Tuning.Goblin))

    const assets = { tree.Nodes.GoblinExtraDrop.Levels[1].Values.Item }
    for _, list in { tree.Tuning.Favored.StoredRewards, tree.Tuning.Favored.EliteRewards, tree.Tuning.Goblin.Rewards } do
        for _, reward in list do
            table.insert(assets, reward.Asset)
        end
    end
    for _, asset in assets do
        if not Information:GetAsset(asset) then
            warn(`[SkillTree] Rift tuning gives {asset}, which isn't a real item`)
        end
    end
end

export type Class = BaseTreeEffects.Class & {
    GoblinBossPending: boolean?
}

function RiftEffects.new(context: BaseTreeEffects.Context): Class
    return setmetatable(BaseTreeEffects.new(context) :: any, RiftEffects)
end

-- Drops go straight into the player's inventory and the end screen, win or lose
function RiftEffects.GiveRewards(self: Class, rewards: { { Asset: string, Amount: number } })
    if #rewards == 0 or self:IsDestroyed() then
        return
    end
    const gameClass = self.Game
    const gamePlayer = gameClass.GamePlayers[self.Player]
    if not gamePlayer then
        return
    end
    if gameClass.CanReceiveRewards and not gameClass:CanReceiveRewards(self.Player) then
        return
    end
    for _, reward in rewards do
        const ok, problem = pcall(gamePlayer.AddRewardDrop, gamePlayer, reward, REWARD_SOURCE)
        if not ok then
            warn(`[SkillTree] Couldn't give {self.Player} {reward.Asset}: {problem}`)
        end
    end
end

return RiftEffects
