local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)

return function(context, unitKey: string)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return "Only usable in Expeditions!"
    end

    currentGame.ForcedNextEncounter = unitKey

    local queue = currentGame:GetNodeQueue()
    local nodes = currentGame:GetGridNodes()

    local gameParams = currentGame:GetParameters()

    local function forceNodeType(index: number?, nodeType: string)
        if not index or not nodes[index] then
            return
        end

        local updated = table.clone(nodes[index])
        updated.Node = nodeType
        updated.Rewards = ExpeditionsInfo:GenerateNodeRewards(nodeType, gameParams)
        updated.Modifiers = ExpeditionsInfo:GenerateNodeModifiers(nodeType, gameParams)
        updated.Resistances = ExpeditionsInfo:GenerateNodeResistances(nodeType, gameParams)

        currentGame.Replica:Set({ "GridNodes", index }, updated)
    end

    forceNodeType(queue[2], "Encounter")
    forceNodeType(queue[3], "Defense")
end
