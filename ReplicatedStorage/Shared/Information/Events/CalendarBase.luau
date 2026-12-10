local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Calendars =
    require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"):WaitForChild("Calendars"))
local BaseEvent = require(script.Parent.Base)

local Event = table.clone(BaseEvent)

function Event:GetPlayerCalendarData(playerData: {}?)
    local playerData = playerData or {}
    local calendarData = playerData.CalendarData or {}
    return calendarData[self.Calendar] or {}
end

function Event:GetPlayerRewardData(playerData: {}?)
    local calendarData = self:GetPlayerCalendarData(playerData)
    return calendarData.Rewards or {}
end

function Event:GetCalendarInfo(): {}
    return Calendars[self.Calendar] or {}
end

function Event:GetCalendarRewards(): {}
    local calendarInfo = self:GetCalendarInfo()
    return calendarInfo.Rewards or {}
end

function Event:GetProgress(playerData: {}?): number
    local playerRewardData = self:GetPlayerRewardData(playerData)
    local calendarRewards = self:GetCalendarRewards()
    local progress = 0

    for rewardIndex, rewardEntries in calendarRewards do
        if playerRewardData[tostring(rewardIndex)] then
            progress += 1
        end
    end
    return progress
end

function Event:GetMaxProgress(): number
    local calendarRewards = self:GetCalendarRewards()
    return #calendarRewards
end

function Event:GetRewardPreview(): {}
    local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
    local calendarRewards = self:GetCalendarRewards()
    local totalRewards = {}

    for _, rewardEntries in calendarRewards do
        for _, rewardEntry in rewardEntries do
            table.insert(totalRewards, rewardEntry)
        end
    end
    return Information:MergeRewardEntries(totalRewards)
end

function Event:HasNotification(playerData: {}?): boolean
    local playerRewardData = self:GetPlayerRewardData(playerData)

    for _, isClaimed in playerRewardData do
        if not isClaimed then
            return true
        end
    end
    return false
end

return Event
