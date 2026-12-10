local Clock = require(script.Parent.Clock)
local Signal = require("@packages/Signal")

--[[
How long an effect lasts. Starts when the effect is applied and fires Expired once, at the
end. It only reports the end: the effect decides what expiring means (usually self:End()).

Duration can be math.huge for an effect that's meant to be permanent.
]]

local Lifetime = {}
Lifetime.__index = Lifetime

export type Class = typeof(setmetatable(
    {} :: {
        Clock: Clock.Class,
        Duration: number,
        EndsAt: number?,
        HasExpired: boolean,

        Expired: Signal.Signal<>
    },
    Lifetime
))

function Lifetime.new(clock: Clock.Class, duration: number): Class
    return setmetatable({
        Clock = clock,
        Duration = duration,
        EndsAt = nil,
        HasExpired = false,

        Expired = Signal.new()
    }, Lifetime)
end

function Lifetime.Start(self: Class, now: number)
    self.EndsAt = now + self.Duration
end

function Lifetime.Step(self: Class, now: number)
    if self.HasExpired or not self.EndsAt then
        return
    end
    if now < self.EndsAt then
        return
    end

    self.HasExpired = true
    self.Expired:Fire()
end

-- The full duration still to run, or until it runs out
function Lifetime.GetRemaining(self: Class): number
    local now = self.Clock:Now()
    if not self.EndsAt or not now then
        return self.Duration
    end
    return math.max(self.EndsAt - now, 0)
end

-- At least the full duration (or `duration`, e.g. a stronger reapply's) from now. Never
-- shortens it
function Lifetime.Refresh(self: Class, duration: number?)
    local now = self.Clock:Now()
    if not self.EndsAt or not now or self.HasExpired then
        return
    end
    self.EndsAt = math.max(self.EndsAt, now + (duration or self.Duration))
end

function Lifetime.Extend(self: Class, seconds: number)
    if not self.EndsAt or self.HasExpired then
        return
    end
    self.EndsAt += seconds
end

function Lifetime.Destroy(self: Class)
    self.Expired:Destroy()
end

return Lifetime
