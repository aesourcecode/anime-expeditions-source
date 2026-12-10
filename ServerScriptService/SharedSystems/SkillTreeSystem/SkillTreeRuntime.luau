--[[

SkillTreeRuntime

Applies skill tree nodes in expedition stage games. Nodes are read when a player joins the
game, so changes made in the lobby show up next game.

--]]

const Gamemodes = require("@game/ReplicatedStorage/Shared/Information/Gamemodes")
const Maid = require("@packages/Maid")
const Nodes = require("@game/ReplicatedStorage/Nodes")
const SkillTreeProfile = require("./SkillTreeProfile")
const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")
const TreeEffects = require("./TreeEffects")
const t = require("@packages/t")

const SkillTreeRuntime = {}

local runtimeMaid: Maid.Class? = nil

-- nil if the game isn't an expedition stage
function SkillTreeRuntime.getTreeForGame(gameClass: any): SkillTrees.Tree?
    assert(t.table(gameClass))

    const parameters = gameClass:GetParameters()
    if not parameters or parameters.ExpeditionStage == nil then
        return nil
    end
    const gamemode = gameClass:GetGamemode()
    return if type(gamemode) == "string" then SkillTrees.getTreeForGamemode(gamemode) else nil
end

-- Returns the maid for the binding, nil if the game has no tree
function SkillTreeRuntime.bindGame(gameClass: any): Maid.Class?
    const tree = SkillTreeRuntime.getTreeForGame(gameClass)
    if not tree then
        return nil
    end
    const EffectsClass = TreeEffects.getClass(tree.Id)
    const gameMaid = Maid.new()
    const applied: { [Player]: any } = {}

    const function detach(player: Player)
        const effects = applied[player]
        applied[player] = nil
        if effects then
            const ok, problem = pcall(effects.Destroy, effects)
            if not ok then
                warn(`[SkillTree] Failed to clean up {tree.Id} for {player}: {problem}`)
            end
        end
    end

    const function attach(gamePlayer: any)
        const player = gamePlayer.Player
        const playerClass = gamePlayer.PlayerClass
        -- AI players don't have a PlayerClass
        if not player or not playerClass or applied[player] then
            return
        end
        const ok, problem = pcall(function()
            const state = SkillTreeProfile.getTreeState(playerClass, tree.Id)
            const effects = EffectsClass.new({
                Game = gameClass,
                GamePlayer = gamePlayer,
                Player = player,
                PlayerClass = playerClass,
                Tree = tree,
                ActiveNodes = SkillTrees.Rules.getActiveNodes(tree, state),
                -- copied so a save mid game doesn't change this game
                Options = table.clone(state.Options)
            })
            applied[player] = effects
            effects:Apply()
        end)
        if not ok then
            warn(`[SkillTree] Failed to apply {tree.Id} for {player}: {problem}`)
        end
    end

    gameMaid:GiveTask(gameClass.GamePlayerAdded:Connect(attach))
    -- Removing fires before the GamePlayer is cleared, Removed is a backup
    gameMaid:GiveTask(gameClass.GamePlayerRemoving:Connect(detach))
    gameMaid:GiveTask(gameClass.GamePlayerRemoved:Connect(detach))
    gameMaid:GiveTask(function()
        for player in applied do
            detach(player)
        end
    end)
    gameMaid:GiveTask(gameClass.Destroying:Connect(function()
        gameMaid:Destroy()
    end))

    for _, gamePlayer in gameClass.GamePlayers do
        attach(gamePlayer)
    end
    return gameMaid
end

function SkillTreeRuntime.init()
    if runtimeMaid then
        return
    end
    for _, treeId in SkillTrees.getTreeIds() do
        const tree = SkillTrees.getTree(treeId) :: SkillTrees.Tree
        assert(Gamemodes[tree.Gamemode], `Skill tree {treeId} uses unknown gamemode {tree.Gamemode}`)
    end

    const maid = Maid.new()
    runtimeMaid = maid
    const boundGames: { [Maid.Class]: true } = {}

    Nodes.GAME_STARTED:IgnoreClient()
    maid:GiveTask(Nodes.GAME_STARTED:Connect(function(gameClass: any)
        const gameMaid = SkillTreeRuntime.bindGame(gameClass)
        if gameMaid then
            boundGames[gameMaid] = true
            gameMaid:GiveTask(function()
                boundGames[gameMaid] = nil
            end)
        end
    end))
    maid:GiveTask(function()
        for gameMaid in boundGames do
            gameMaid:Destroy()
        end
    end)
end

function SkillTreeRuntime.destroy()
    if runtimeMaid then
        runtimeMaid:Destroy()
        runtimeMaid = nil
    end
end

return SkillTreeRuntime
