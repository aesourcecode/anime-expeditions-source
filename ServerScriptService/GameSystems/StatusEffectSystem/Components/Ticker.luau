local Clock = require(script.Parent.Clock)
local Signal = require("@packages/Signal")

--[[
A tick schedule: {Ticks} ticks, {Interval} seconds apart (or spread over {Over} seconds).
Fires TickDue with the tick's index when one is due. It doesn't deal damage: the effect
decides what a tick does.

By default the first tick is due as soon as it starts, like the old status effects. Each
tick is scheduled from the previous one's due time, not from when it fired, so the
schedule never drifts.
]]

local Ticker = {}
Ticker.__index = Ticker

export type Options = {
    Ticks: number,
    Interval: number?,
    Over: number?, -- spread the ticks over this many seconds, if Interval isn't given
    FirstTickImmediate: boolean? -- default true
}

export type Class = typeof(setmetatable(
    {} :: {
        Clock: Clock.Class,
        Ticks: number,
        Interval: number,
        FirstTickImmediate: boolean,

        TicksLeft: number,
        TickIndex: number,
        NextTickAt: number?,

        TickDue: Signal.Signal<number>
    },
    Ticker
))

function Ticker.new(clock: Clock.Class, options: Options): Class
    local ticks = options.Ticks
    return setmetatable({
        Clock = clock,
        Ticks = ticks,
        Interval = options.Interval or (options.Over or 0) / math.max(ticks, 1),
        FirstTickImmediate = options.FirstTickImmediate ~= false,

        TicksLeft = ticks,
        TickIndex = 0,
        NextTickAt = nil,

        TickDue = Signal.new()
    }, Ticker)
end

function Ticker.Start(self: Class, now: number)
    self.NextTickAt = if self.FirstTickImmediate then now else now + self.Interval
end

function Ticker.Step(self: Class, now: number)
    if self.TicksLeft <= 0 or not self.NextTickAt then
        return
    end
    if now < self.NextTickAt then
        return
    end

    self.TicksLeft -= 1
    self.TickIndex += 1
    self.NextTickAt += self.Interval
    self.TickDue:Fire(self.TickIndex)
end

function Ticker.GetRemainingTicks(self: Class): number
    return self.TicksLeft
end

-- Takes the next tick now without firing TickDue, for an effect that deals it itself
-- (e.g. completing early). Returns its index, or nil once none are left
function Ticker.TakeNext(self: Class): number?
    if self.TicksLeft <= 0 then
        return nil
    end

    self.TicksLeft -= 1
    self.TickIndex += 1
    if self.NextTickAt then
        self.NextTickAt += self.Interval
    end
    return self.TickIndex
end

-- {Ticks} ticks again. KeepPhase leaves a tick that's already scheduled at its time, so
-- restarting more often than every Interval can't hold ticks back. Never fires a tick
-- itself
function Ticker.Restart(self: Class, options: { KeepPhase: boolean? }?)
    local now = self.Clock:Now()
    if not now or not self.NextTickAt then
        return
    end

    local keepPhase = options and options.KeepPhase
    if not keepPhase or self.TicksLeft <= 0 then
        self.NextTickAt = now + self.Interval
    end
    self.TicksLeft = self.Ticks
    self.TickIndex = 0
end

function Ticker.Destroy(self: Class)
    self.TickDue:Destroy()
end

return Ticker
