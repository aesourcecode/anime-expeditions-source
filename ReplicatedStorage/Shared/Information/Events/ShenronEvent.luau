local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name },
    ShopKey = "EventCoin",

    -- Styling
    DisplayName = "Dragon's Wish",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,
    Frame = "Ink",

    -- Config
    MaxChapter = 7,
    UnlockInterval = 24 * 60 * 60,
    Schedule = {},

    MapName = "WestCity",
    Gradient = Colors.Gradients.Shenron,
    -- Unit = "Cell",

    Label = "Wish Event",
    HideQuests = true,
    ClaimAllAllowed = true,
    LayoutOrder = -10
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetChapterUnlockTime(chapterIndex: number, now: number?, currentUpdate: number): number
    local currentSchedule = self:GetCurrentSchedule(now, currentUpdate)
    local unlockInterval = self.UnlockInterval or 24 * 60 * 60

    if currentSchedule then
        local startTime = currentSchedule.StartTime
        if startTime then
            local intervalStart = startTime - (startTime % unlockInterval)
            local offset = (chapterIndex - 1) * unlockInterval
            return intervalStart + offset
        else
            task.spawn(function()
                error(`This event requires a StartTime to be defined!`)
            end)
        end
    end
    return os.time() + unlockInterval
end

function Event:IsChapterUnlocked(chapterIndex: number, now: number?, currentUpdate: number): number
    local unlockTime = self:GetChapterUnlockTime(chapterIndex, now, currentUpdate)
    local now = now or os.time()
    return now >= unlockTime
end

function Event:GetWishOrbsLeft(playerData: {}): number
    -- Check if all required quests are claimed
    local eventQuests = self:GetEventQuests()
    local playerQuests = self:GetPlayerQuestData(playerData)
    local output, unfinishedChapters = 0, {}

    for questId, questInfo in eventQuests do
        local questData = playerQuests[questId] or {}
        if questData.Claimed then
            continue
        end

        local chapterIndex = questInfo.Chapter
        if unfinishedChapters[chapterIndex] then
            continue
        end

        output += 1
        unfinishedChapters[chapterIndex] = true
    end
    return output
end

function Event:IsWishAvailable(playerData: {}): boolean
    -- Check if claimed first
    local eventData = self:GetEventData(playerData) or {}
    local hasClaimedWish = eventData.ClaimedWish
    if hasClaimedWish ~= nil then
        return false
    end

    local wishOrbsLeft = self:GetWishOrbsLeft(playerData)
    return wishOrbsLeft <= 0
end

return Event
