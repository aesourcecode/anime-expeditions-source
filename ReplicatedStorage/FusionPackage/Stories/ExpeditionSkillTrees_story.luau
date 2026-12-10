const Fusion = require("@packages/Fusion")
const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
const State = require("@game/ReplicatedStorage/FusionPackage/State")
const Children = Fusion.Children
const peek = Fusion.peek
const scoped = Fusion.scoped

const Components = {
    ExpeditionMap = require("@game/ReplicatedStorage/FusionPackage/Components/Menu/ExpeditionMap")
}

const Rules = SkillTrees.Rules

const SAVED: { [string]: SkillTrees.SavedTree } = {
    Rift = {
        Exp = 420,
        Spent = 1300,
        Nodes = { FavoredUnits = 1, FavoredStoredEnemies = 1, UnitDamage = 1, CritChance = 1, TreasureGoblin = 1 },
        DisabledNodes = { FavoredStoredEnemies = true }
    },
    Raid = { Exp = 650, Spent = 600, Nodes = { Banners = 1, BannerAura = 1, Gates = 1 } },
    BossRush = { Exp = 900, Spent = 700, Nodes = { AutoClear = 1, Contracts = 1, Hordes = 1 } }
}

return function(target: Instance)
    const scope = scoped(Fusion, State, Components)
    const data = scope:Value(table.clone(SAVED))

    const function update(treeId: string, change: (saved: SkillTrees.SavedTree) -> ())
        const all = table.clone(peek(data))
        const saved = table.clone(all[treeId] or {})
        change(saved)
        all[treeId] = saved
        data:set(all)
    end

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = scope:ExpeditionMap({
            Run = scope:Value(nil),
            Page = "Skill Trees",
            SkillTree = "Rift",
            SkillTreeData = data,
            OnPurchaseNode = function(treeId: string, nodeId: string)
                const tree = SkillTrees.getTree(treeId) :: SkillTrees.Tree
                const state = Rules.getTreeState(peek(data)[treeId])
                if not Rules.canPurchase(tree, state, nodeId) then
                    return
                end
                const cost = Rules.getNextCost(tree, state, nodeId) :: number
                update(treeId, function(saved)
                    saved.Exp = state.Exp - cost
                    saved.Spent = state.Spent + cost
                    const nodes = table.clone(saved.Nodes or {})
                    nodes[nodeId] = Rules.getLevel(state, nodeId) + 1
                    saved.Nodes = nodes
                end)
            end,
            OnSetNodeDisabled = function(treeId: string, nodeId: string, disabled: boolean)
                update(treeId, function(saved)
                    const disabledNodes = table.clone(saved.DisabledNodes or {})
                    disabledNodes[nodeId] = if disabled then true else nil
                    saved.DisabledNodes = disabledNodes
                end)
            end,
            OnSetTreeDisabled = function(treeId: string, disabled: boolean)
                update(treeId, function(saved)
                    saved.Disabled = if disabled then true else nil
                end)
            end
        })
    }

    return function()
        scope:doCleanup()
    end
end
