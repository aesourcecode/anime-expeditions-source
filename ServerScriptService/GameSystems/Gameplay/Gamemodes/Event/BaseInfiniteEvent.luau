local ServerScriptService = game:GetService("ServerScriptService")

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local InfiniteGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Infinite)

local BaseEvent = {}
BaseEvent.__index = BaseEvent
setmetatable(BaseEvent, InfiniteGamemode)

type BaseEvent = typeof(setmetatable({} :: {}, BaseEvent))

export type Class = BaseEvent & InfiniteGamemode.Class

function BaseEvent.new(params: GameClass.Parameters?): Class
    local self = setmetatable(InfiniteGamemode.new(params) :: any, BaseEvent) :: Class
    setmetatable(BaseEvent, InfiniteGamemode)
    return self
end

function BaseEvent.HasNextStage(self: Class)
    return false
end

function BaseEvent.VerifyAllPlayersCanPlay(self: Class)
    return true
end

function BaseEvent.Next(self: Class) end
function BaseEvent.SetNextParameters(self: Class) end

return BaseEvent
