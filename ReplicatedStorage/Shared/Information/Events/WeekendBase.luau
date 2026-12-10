local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TimeInfo = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"):WaitForChild("TimeInfo"))
local BaseEvent = require(script.Parent.Base)

local Event = table.clone(BaseEvent)

function Event:GetCurrentSchedule(now: number?, currentUpdate: number): number?
    local schedule = self.Schedule or {}
    local now = now or os.time()

    -- Check for manual schedules
    for index, info in schedule do
        local startTime, startUpdate = info.StartTime, info.StartUpdate
        if startTime and startTime < now then
            continue
        end
        if startUpdate and startUpdate < currentUpdate then
            continue
        end

        if self:IsScheduleActive(info, now, currentUpdate) then
            return info
        end
    end

    local startTime
    if TimeInfo:IsWeekend(now) then
        startTime = now - TimeInfo:GetTimeSinceWeekendStarted(now)
    else
        startTime = now + TimeInfo:GetTimeBeforeWeekend(now)
    end

    local endTime = startTime + #TimeInfo.WeekendDays * 24 * 60 * 60
    return {
        StartTime = startTime,
        EndTime = endTime
    }
end

return Event
