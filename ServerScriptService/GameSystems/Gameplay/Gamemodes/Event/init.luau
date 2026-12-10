local ServerScriptService = game:GetService("ServerScriptService")

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

local Event = {}

local Events = {}
for _, module in script:GetChildren() do
    Events[module.Name] = require(module)
end

function Event.new(params: GameClass.Parameters?)
    local eventId = params.EventId
    if Events[eventId] then
        return Events[eventId].new(params)
    else
        return Events.BaseEvent.new(params)
    end
end

return Event
