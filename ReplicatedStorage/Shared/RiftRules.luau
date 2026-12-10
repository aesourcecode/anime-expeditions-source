local Rules = {
    MaxClears = 2,
    ResetInterval = 60 * 60
}

-- Mirror the server's lazy hourly reset without waiting for another entry attempt.
function Rules.GetStatus(now: number, hourStart: number?, count: number?, inProgress: number?)
    local currentHour = now - now % Rules.ResetInterval
    local isCurrent = hourStart == currentHour
    local cleared = if isCurrent then math.clamp(math.floor(count or 0), 0, Rules.MaxClears) else 0
    return {
        Remaining = Rules.MaxClears - cleared,
        ResetSeconds = math.max(0, math.ceil(currentHour + Rules.ResetInterval - now)),
        InProgress = isCurrent and inProgress ~= nil
    }
end

return table.freeze(Rules)
