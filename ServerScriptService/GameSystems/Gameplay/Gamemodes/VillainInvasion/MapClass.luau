local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local GameMapClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.MapClass)
local PlayerGroupClass = require(ServerStorage.Modules.PlayerGroupClass)
local Types = require(ReplicatedStorage.Shared.Types)

local MapClass = {}
MapClass.__index = MapClass

export type Class = GameMapClass.Class

function MapClass.new(params: Types.QueueData, playerGroup: PlayerGroupClass.Class)
    local self = setmetatable(GameMapClass.new(params, playerGroup) :: any, MapClass) :: Class
    setmetatable(MapClass, GameMapClass)
    return self
end

function MapClass.GetVisualizerPaths(self: Class)
    local map = self:GetMap()
    local paths = self:GetPaths()

    local visiblePaths = {}
    for pathIndex, paths in paths do
        local pathModel = map:FindFirstChild(`Path{pathIndex}`)
        for _, part in pathModel and pathModel:GetChildren() or {} do
            if part.Transparency ~= 1 then
                visiblePaths[pathIndex] = paths
            end
            break
        end
    end
    return visiblePaths
end

return MapClass
