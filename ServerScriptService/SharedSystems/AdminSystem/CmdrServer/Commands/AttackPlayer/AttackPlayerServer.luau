local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local UnitUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UnitUtils"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, player, unitName, skillName)
    if true then
        return "NO MORE FUN"
    end

    for _, player in Players:GetPlayers() do
        UnitUtils:ProvideVFXAssets(player, unitName, skillName)
    end

    local character = context.Executor.Character
    local target = player.Character --player == context.Executor and game.Workspace.NPCS.Rig1 or player.Character

    Nodes.ATTACK_PLAYER:FireAllClients(character, target, unitName, skillName)
    return "boom"
end
