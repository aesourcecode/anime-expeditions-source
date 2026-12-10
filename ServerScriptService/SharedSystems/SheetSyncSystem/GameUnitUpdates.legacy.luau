--[[
    Updates all placed units' stats when new Unit sheet changes are detected.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Nodes = require(ReplicatedStorage.Nodes)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

Nodes.LIVE_SYNC_CHANGES:IgnoreClient()
Nodes.LIVE_SYNC_CHANGES:Connect(function(moduleName: string)
    if moduleName ~= "Units" then
        return
    end

    for _, gameClass in GameClass.PlayerGames do
        for _, gamePlayer in gameClass.GamePlayers do
            for _, gameUnit in gamePlayer.GameUnits do
                gameUnit:UpdateStats()
            end
        end
    end
end)
