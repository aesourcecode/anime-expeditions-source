local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EventInformation = require(ReplicatedStorage.Shared.Information.Events.GoldenHourEvent)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

local BaseGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Story)

local GoldenHourEvent = {}
GoldenHourEvent.__index = GoldenHourEvent

type GoldenHourEvent = typeof(setmetatable({} :: {}, GoldenHourEvent))

export type Class = GoldenHourEvent & GameClass.Class

function GoldenHourEvent.new(params: GameClass.Parameters?): Class
    local queueData = EventInformation:GetBoostedQueueData()
    local self = setmetatable(BaseGamemode.new(TableUtils.Merge(params, queueData)) :: any, GoldenHourEvent) :: Class
    setmetatable(GoldenHourEvent, BaseGamemode)

    print("running golden hour event gamemode")
    self:UpdateMapData()

    return self
end

function GoldenHourEvent.UpdateScaling(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Story"
    parameters.Type = "GoldenHourEvent"
    GameClass.UpdateScaling(self, parameters)
end

function GoldenHourEvent.IsRestartDisabled(self: Class)
    local parameters = self:GetParameters()
    local eventQueueData = EventInformation:GetBoostedQueueData()

    local sameMapName = parameters.MapName == eventQueueData.MapName
    local isVictory = self:GetCurrentGameState() == "Victory"

    return sameMapName == false or isVictory
end

function GoldenHourEvent.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Story"
    return BaseGamemode.UpdateMapData(self, parameters)
end

return GoldenHourEvent
