local EventClass = require("../EventClass")

local ReleaseTournament = {}
ReleaseTournament.__index = ReleaseTournament

type ReleaseTournament = typeof(setmetatable({} :: {}, ReleaseTournament))
export type Class = EventClass.Class & ReleaseTournament

function ReleaseTournament.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, ReleaseTournament) :: Class
    setmetatable(ReleaseTournament, EventClass)

    return self
end

function ReleaseTournament.OnStart(self: Class)
    EventClass.OnStart(self)

    -- Nodes.TOURNAMENT_START:InvokeSelf("Release", true)
end

function ReleaseTournament.OnEnd(self: Class)
    EventClass.OnEnd(self)

    -- Nodes.TOURNAMENT_END:FireSelf("Release")
end

return ReleaseTournament
