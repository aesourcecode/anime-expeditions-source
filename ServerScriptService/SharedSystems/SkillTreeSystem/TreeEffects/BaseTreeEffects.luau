--[[

BaseTreeEffects

Base class for what a tree's nodes do in game. One per player per game. Subclasses add a
function per node to NodeEffects, anything they set up goes on self.Maid.

--]]

const Maid = require("@packages/Maid")
const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
const t = require("@packages/t")

const Rules = SkillTrees.Rules
const EMPTY = table.freeze({})

export type Context = {
    Game: any,
    GamePlayer: any,
    Player: Player,
    PlayerClass: any,
    Tree: SkillTrees.Tree,
    ActiveNodes: { [string]: number },
    Options: { [string]: any }
}

-- Called once per active node when the player joins the game
export type NodeEffect = (self: Class, level: number, values: SkillTrees.Values) -> ()

const CONTEXT_CHECK = t.interface({
    Game = t.table,
    GamePlayer = t.table,
    Player = t.instanceIsA("Player"),
    PlayerClass = t.table,
    Tree = t.table,
    ActiveNodes = t.map(t.string, t.integer),
    Options = t.table
})

const BaseTreeEffects = {}
BaseTreeEffects.__index = BaseTreeEffects

-- Subclasses set their own
BaseTreeEffects.NodeEffects = table.freeze({}) :: { [string]: NodeEffect }

export type Class = typeof(setmetatable(
    {} :: Context & {
        Maid: Maid.Class,
        Destroyed: boolean?,
        NodeEffects: { [string]: NodeEffect }
    },
    BaseTreeEffects
))

function BaseTreeEffects.new(context: Context): Class
    assert(CONTEXT_CHECK(context))

    const self = setmetatable(table.clone(context) :: any, BaseTreeEffects)
    self.Maid = Maid.new()
    return self
end

-- One node erroring won't stop the others
function BaseTreeEffects.Apply(self: Class)
    for nodeId, level in self.ActiveNodes do
        const effect = self.NodeEffects[nodeId]
        if not effect then
            continue
        end
        const ok, problem = pcall(effect, self, level, self:GetValues(nodeId))
        if not ok then
            warn(`[SkillTree] {self.Tree.Id}.{nodeId} failed for {self.Player}: {problem}`)
        end
    end
end

-- 0 if the node isn't active
function BaseTreeEffects.GetLevel(self: Class, nodeId: string): number
    return self.ActiveNodes[nodeId] or 0
end

function BaseTreeEffects.HasNode(self: Class, nodeId: string): boolean
    return self:GetLevel(nodeId) > 0
end

-- Values for the player's level of the node
function BaseTreeEffects.GetValues(self: Class, nodeId: string): SkillTrees.Values
    return Rules.getValues(self.Tree, nodeId, self.ActiveNodes[nodeId])
end

-- A setting the player saved on this tree, nil if they haven't
function BaseTreeEffects.GetOption(self: Class, key: string): any
    return self.Options[key]
end

-- The tree's Tuning section, empty table if it has none
function BaseTreeEffects.GetTuning(self: Class, section: string): { [string]: any }
    const tuning = self.Tree.Tuning
    return tuning and tuning[section] or EMPTY
end

function BaseTreeEffects.IsDestroyed(self: Class): boolean
    return self.Destroyed == true
end

function BaseTreeEffects.Destroy(self: Class)
    self.Destroyed = true
    self.Maid:Destroy()
end

return BaseTreeEffects
