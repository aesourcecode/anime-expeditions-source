local Time = {}
Time.SECONDS_IN_DAY = 86400
Time.SECONDS_IN_WEEK = 604800
Time.SECONDS_IN_HOUR = 3600

function Time:GetCurrentMinute(Timer: number)
    local utc = workspace:GetServerTimeNow()
    local date = os.date("!*t", utc)
    return date.min
end

function Time:GetCurrentHour()
    local utc = workspace:GetServerTimeNow()
    local date = os.date("!*t", utc)
    return date.hour
end

function Time:GetCurrentSecond()
    local utc = workspace:GetServerTimeNow()
    local date = os.date("!*t", utc)
    return date.sec
end

function Time:GetCurrentDay(Timer: number)
    local utc = workspace:GetServerTimeNow()
    local date = os.date("!*t", utc)
    return date.day
end

function Time:GetTimeUntilFromHourStart(Offset: number)
    local utc = workspace:GetServerTimeNow()
    local hourStart = utc - (utc % self.SECONDS_IN_HOUR)
    local targetTime = hourStart + Offset
    return self:GetTimeUntil(utc, targetTime)
end

function Time:GetRemainingTimeInInterval(Interval: number)
    local currentTime = os.time()
    local startTime = currentTime - currentTime % Interval
    local remainingTime = math.clamp(Interval - currentTime % Interval, 0, Interval)
    return remainingTime, startTime
end

function Time:GetElapsedTime(CurrentTime: number, Since: number)
    return CurrentTime - Since
end

function Time:HasDurationPassed(CurrentTime: number, Since: number, Duration: number)
    return self:GetElapsedTime(CurrentTime, Since) >= Duration
end

function Time:GetTimeUntil(CurrentTime: number, FutureTime: number)
    return math.max(0, FutureTime - CurrentTime)
end

function Time:GetProgress(CurrentTime: number, StartTime: number, Duration: number)
    local progress = (CurrentTime - StartTime) / Duration
    return math.clamp(progress, 0, 1)
end

function Time:GetRemainingTimeWithinDuration(CurrentTime: number, StartTime: number, Duration: number)
    return (StartTime + Duration) - CurrentTime
end

return Time
