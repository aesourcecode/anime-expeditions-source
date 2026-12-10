local EventClass = require("../EventClass")

local Mastrr = {}
Mastrr.__index = Mastrr

type Mastrr = typeof(setmetatable({} :: {}, Mastrr))
export type Class = Mastrr & EventClass.Class

function Mastrr.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, Mastrr) :: Class
    setmetatable(Mastrr, EventClass)

    return self
end

return Mastrr
