local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TimeManager = require(ReplicatedStorage.Shared.TimeManager)

--[[
An effect's own time: its TimeManager's time (game speed and game pause included) minus
the time this effect spent paused. Components read time from here, so pausing the effect
freezes all of them without any of them knowing about pauses.

Pauses are counted, so two sources pausing the same effect both have to resume it.
]]

local Clock = {}
Clock.__index = Clock

export type Class = typeof(setmetatable(
    {} :: {
        TimeManager: TimeManager.Class,
        PauseCount: number,
        PausedAt: number?,
        PausedTotal: number
    },
    Clock
))

function Clock.new(timeManager: TimeManager.Class): Class
    return setmetatable({
        TimeManager = timeManager,
        PauseCount = 0,
        PausedAt = nil,
        PausedTotal = 0
    }, Clock)
end

-- nil once the TimeManager is destroyed: there's no time left to run on
function Clock.Now(self: Class): number?
    local time = self.TimeManager.Time
    if not time then
        return nil
    end

    local pausedFor = if self.PausedAt then time - self.PausedAt else 0
    return time - self.PausedTotal - pausedFor
end

function Clock.Pause(self: Class)
    self.PauseCount += 1
    if self.PauseCount == 1 then
        self.PausedAt = self.TimeManager.Time
    end
end

function Clock.Resume(self: Class)
    if self.PauseCount == 0 then
        return
    end

    self.PauseCount -= 1
    if self.PauseCount == 0 and self.PausedAt then
        local time = self.TimeManager.Time or self.PausedAt
        self.PausedTotal += time - self.PausedAt
        self.PausedAt = nil
    end
end

function Clock.IsPaused(self: Class): boolean
    return self.PauseCount > 0
end

return Clock
