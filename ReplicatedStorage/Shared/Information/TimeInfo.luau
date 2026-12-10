local TimeInfo = {}

-- Saturday, Sunday
TimeInfo.WeekendDays = { 1, 7 }

function TimeInfo:IsWeekend(now: number?): boolean
    local dayOfWeek = os.date("!*t", now).wday
    return table.find(TimeInfo.WeekendDays, dayOfWeek) ~= nil
end

-- in seconds
function TimeInfo:GetTimeBeforeWeekend(now: number?): number
    local currentTime = os.date("!*t", now)
    local dayOfWeek = currentTime.wday

    if table.find(TimeInfo.WeekendDays, dayOfWeek) then
        return 0
    end

    local currentSec = currentTime.hour * 3600 + currentTime.min * 60 + currentTime.sec
    local nextWeekendDay

    for i = 1, 7 do
        local checkDay = ((dayOfWeek - 1 + i) % 7) + 1
        if table.find(TimeInfo.WeekendDays, checkDay) then
            nextWeekendDay = checkDay
            break
        end
    end

    if not nextWeekendDay then
        return nil
    end

    local daysUntil = (nextWeekendDay - dayOfWeek) % 7
    local secondsUntil = daysUntil * 86400 - currentSec
    if secondsUntil < 0 then
        secondsUntil = secondsUntil + 7 * 86400
    end

    return secondsUntil
end

function TimeInfo:GetTimeSinceWeekendStarted(now: number?): number
    local currentTime = os.date("!*t", now)
    local dayOfWeek = currentTime.wday

    -- Not weekend
    if not table.find(TimeInfo.WeekendDays, dayOfWeek) then
        return 0
    end

    local currentSec = currentTime.hour * 3600 + currentTime.min * 60 + currentTime.sec

    -- Find the first day of the current consecutive weekend.
    local lastWeekendDay = dayOfWeek
    for i = 1, 6 do
        local checkDay = ((dayOfWeek - 1 - i) % 7) + 1
        if not table.find(TimeInfo.WeekendDays, checkDay) then
            break
        end
        lastWeekendDay = checkDay
    end

    if not lastWeekendDay then
        return nil
    end

    local daysSince = (dayOfWeek - lastWeekendDay) % 7
    local secondsSince = daysSince * 86400 + currentSec

    return secondsSince
end

return TimeInfo
