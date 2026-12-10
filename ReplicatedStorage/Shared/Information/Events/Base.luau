local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

type ScheduleInfo = {
    StartTime: number?,
    EndTime: number?,
    StartUpdate: number?,
    EndUpdate: number?
}

local Event = {}
Event.__index = Event

function Event:HasScheduleEnded(scheduleInfo: ScheduleInfo, now: number?, currentUpdate: number): boolean
    local endTime, endUpdate = scheduleInfo.EndTime, scheduleInfo.EndUpdate

    -- EndTimes/EndUpdate
    if not self.Permanent then
        if endTime and now > endTime then
            return true
        end
        if endUpdate and currentUpdate >= endUpdate then
            return true
        end
    end
    return false
end

function Event:IsScheduleActive(scheduleInfo: ScheduleInfo, now: number?, currentUpdate: number): boolean
    local startTime, endTime = scheduleInfo.StartTime, scheduleInfo.EndTime
    local startUpdate, endUpdate = scheduleInfo.StartUpdate, scheduleInfo.EndUpdate

    if startTime and now < startTime then
        return false
    end
    if startUpdate and currentUpdate < startUpdate then
        return false
    end

    -- EndTimes/EndUpdate
    if not self.Permanent then
        if endTime and now > endTime then
            return false
        end
        if endUpdate and currentUpdate >= endUpdate then
            return false
        end
    end
    return true
end

function Event:GetCurrentSchedule(now: number?, currentUpdate: number): ScheduleInfo?
    local schedule = self.Schedule or {}
    local now = now or os.time()

    for index, info in schedule do
        local startTime, startUpdate = info.StartTime, info.StartUpdate
        if startTime and startTime < now then
            continue
        end
        if startUpdate and startUpdate < currentUpdate then
            continue
        end

        if not self:HasScheduleEnded(info, now, currentUpdate) then
            return info
        end
        return schedule[index - 1] or info
    end
    return schedule[#schedule]
end

function Event:IsActive(now: number?, currentUpdate: number): boolean
    local currentSchedule = self:GetCurrentSchedule(now, currentUpdate)
    if currentSchedule then
        return self:IsScheduleActive(currentSchedule, now, currentUpdate), currentSchedule
    end
    return false
end

function Event:IsVisible(now: number?, currentUpdate: number): boolean
    if self.Disabled or self.Hidden then
        return false
    end

    local currentSchedule = self:GetCurrentSchedule(now, currentUpdate)
    if currentSchedule then
        local isActive = self:IsScheduleActive(currentSchedule, now, currentUpdate)
        if isActive then
            return true
        end
        local hasEnded = self:HasScheduleEnded(currentSchedule, now, currentUpdate)
        if hasEnded then
            return false
        end
        if currentSchedule.StartUpdate and currentSchedule.StartUpdate > currentUpdate then
            return false
        end
    elseif self.Permanent then
        return true
    else
        return false
    end
    return true
end

function Event:GetEventData(playerData: {}?): {}?
    local playerData = playerData or {}
    local playerEventData = playerData.EventData or {}
    return playerEventData[self.DataKey]
end

function Event:GetRemainingProgress(playerData: {}?): number
    local currentProgress = self:GetProgress(playerData)
    local maxProgress = self:GetMaxProgress(playerData) or 1
    return math.max(maxProgress - currentProgress, 0)
end

function Event:GetProgress(playerData: {}?): number
    local playerEventData = self:GetEventData(playerData) or {}
    local currentProgress = playerEventData.Progress or 0
    return currentProgress
end

function Event:IsCompleted(playerData: {}?): boolean
    return self:GetRemainingProgress(playerData) <= 0
end

function Event:GetMaxProgress(playerData: {}?): number
    return self.MaxProgress
end

function Event:GetRewardPreview(playerData: {}?): {}?
    return self.RewardPreview
end

function Event:IsBannerVisible(playerData: {}?)
    return true
end

function Event:GetBoost(boostType: string): any?
    local boosts = self.Boosts or {}
    if boostType then
        return boosts[boostType]
    end
    return boosts
end

function Event:ViewEvent()
    Nodes.CLIENT_VIEW_EVENTS:FireSelf(self.DataKey)
end

return Event

--[[
Example Parameters:

Version = 1,

ShopKey = "GoldShop", -- Shop's DataKey Menu = "", -- Menu Name MaxProgress = 5,
ProgressDisplay = "Progress" | "Remaining", -- Display progress as 0 to 100%

Actions = { [1] = { Text = "Go to Event", Color = Colors.Gray, Gradient =
Colors.Gradients.Purple, Action = "TeleportArea", Arguments = {"Evolution"}, }, },

-- Styling DisplayName = "Forge Fever", Descriptions = { [1] = { Text = "Lorem ipsum dolor
sit amet, consectetur adipiscing elit. Proin non venenatis leo.", Item = "Gem", -- Icon
displayed next to description }, }, StartTime = os.time() - 10, EndTime = os.time() + 30,
ResetInterval = 24 * 60 * 60,

MapName = "Dressrosa", -- Displays map image in background Unit = "Sabo", -- Displays unit
on the side Gradient = Colors.Gradients.Yellow, Label = "Boost Event", LayoutOrder =
index,
]]
