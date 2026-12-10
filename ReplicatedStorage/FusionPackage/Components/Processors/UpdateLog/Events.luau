type Schedule = {
    StartUpdate: number?,
    EndUpdate: number?,
    StartTime: number?,
    EndTime: number?
}

-- Match an occurrence to the update that introduced it. Historical membership must not
-- depend on whether that occurrence is still visible today.
local function getOccurrenceUpdate(
    schedule: Schedule,
    updateSchedules: { [string]: Schedule },
    currentUpdate: number
): number?
    if schedule.StartUpdate ~= nil then
        return schedule.StartUpdate
    end
    if schedule.StartTime == nil then
        return nil
    end

    local selectedUpdate, latestStartTime = nil, -math.huge
    for updateKey, updateSchedule in updateSchedules do
        local update = tonumber(updateKey)
        local startTime = updateSchedule.StartTime
        local endTime = updateSchedule.EndTime
        if update == nil or startTime == nil then
            continue
        end
        if endTime == nil then
            for nextUpdateKey, nextSchedule in updateSchedules do
                local nextUpdate = tonumber(nextUpdateKey)
                local nextStartTime = nextSchedule.StartTime
                if nextUpdate and nextUpdate > update and nextStartTime and nextStartTime > startTime then
                    endTime = math.min(endTime or math.huge, nextStartTime)
                end
            end
            -- An old update with an unknown end must not absorb newer events.
            if endTime == nil and update < currentUpdate then
                continue
            end
        end
        if schedule.StartTime < startTime or (endTime and schedule.StartTime >= endTime) then
            continue
        end
        if startTime > latestStartTime then
            selectedUpdate = update
            latestStartTime = startTime
        end
    end
    return selectedUpdate
end

return function(
    eventInfos: { [string]: any },
    update: number,
    currentUpdate: number,
    now: number,
    updateSchedules: { [string]: Schedule },
    playerData: {}?
): { string }
    local output = {}
    local matchedSchedules = {}
    local activeEvents = {}
    if update > currentUpdate then
        return output
    end

    for eventId, eventInfo in eventInfos do
        if not eventInfo.DataKey or eventInfo.Disabled or eventInfo.Hidden or eventInfo.HideFromMenu then
            continue
        end

        for _, schedule in eventInfo.Schedule or {} do
            local occurrenceUpdate = getOccurrenceUpdate(schedule, updateSchedules, currentUpdate)
            if occurrenceUpdate == update then
                matchedSchedules[eventId] = schedule
                break
            end
        end

        -- Until update dates arrive, keep the existing current-update behavior for
        -- time-only events. Do not guess which historical update they belong to.
        if not matchedSchedules[eventId] and update == currentUpdate and eventInfo.IsVisible then
            local schedule = eventInfo:GetCurrentSchedule(now, currentUpdate)
            if schedule and getOccurrenceUpdate(schedule, updateSchedules, currentUpdate) == nil then
                if eventInfo:IsVisible(now, currentUpdate, playerData) then
                    matchedSchedules[eventId] = schedule
                end
            end
        end

        if matchedSchedules[eventId] then
            table.insert(output, eventId)
            activeEvents[eventId] = eventInfo.IsActive ~= nil and eventInfo:IsActive(now, currentUpdate) == true
        end
    end

    table.sort(output, function(a, b)
        local infoA, infoB = eventInfos[a], eventInfos[b]
        if activeEvents[a] ~= activeEvents[b] then
            return activeEvents[a] == true
        end

        local orderA, orderB = infoA.LayoutOrder or 100, infoB.LayoutOrder or 100
        if orderA ~= orderB then
            return orderA < orderB
        end

        local scheduleA, scheduleB = matchedSchedules[a], matchedSchedules[b]
        local startTimeA, startTimeB = scheduleA.StartTime, scheduleB.StartTime
        if startTimeA and startTimeB and startTimeA ~= startTimeB then
            return startTimeA > startTimeB
        end
        return a < b
    end)
    return output
end
