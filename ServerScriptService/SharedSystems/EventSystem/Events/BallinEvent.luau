local EventClass = require("../EventClass")

local BallinEvent = {}
BallinEvent.__index = BallinEvent

type BallinEvent = typeof(setmetatable({} :: {}, BallinEvent))
export type Class = BallinEvent & EventClass.Class

function BallinEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, BallinEvent) :: Class
    setmetatable(BallinEvent, EventClass)

    return self
end

return BallinEvent
