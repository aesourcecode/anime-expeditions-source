local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)
local ExpeditionsInfo = Information.Expeditions

return function(context, nodeType: string)
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(context.Executor)
    if not currentGame or currentGame:GetGamemode() ~= "Expedition" then
        return "Only usable in Expeditions!"
    end

    if not ExpeditionsInfo.NodeTypes[nodeType] then
        return `Invalid node type!`
    end

    if currentGame.NodeState == "AwaitingSelection" then
        return `Game is awaiting selection. Unable to advance node!`
    end

    local nodes = currentGame:GetGridNodes()
    local nodeLookup = ExpeditionsInfo:BuildNodeLookup(nodes)
    local currentNode = currentGame:GetCurrentNode()
    local currentIndex = currentNode and ExpeditionsInfo:GetNodeIndex(nodeLookup, currentNode) or 1

    -- Find the nearest node of that type ahead of the current position
    local targetIndex
    local currentX = currentNode and currentNode.X or 0
    for i, node in nodes do
        if node.Node == nodeType and node.X > currentX then
            targetIndex = i
            break
        end
    end

    if not targetIndex then
        return `No {nodeType} node found ahead of current position!`
    end

    currentGame:ClearEnemies()
    local targetNode = nodes[targetIndex]
    local path = { targetIndex }
    local extended = ExpeditionsInfo:GetPathToNode(nodes, nodeLookup, path, targetIndex, #nodes)
    if extended and #extended > 0 then
        path = extended
    end

    currentGame:SetCurrentNode(targetNode)
    currentGame:SetNodeQueue(path)
    currentGame:OnNodeReached()
    return `Skipped to next {nodeType} node!`
end
