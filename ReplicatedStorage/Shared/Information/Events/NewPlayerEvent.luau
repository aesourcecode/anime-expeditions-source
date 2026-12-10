local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BannerInfo =
    require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"):WaitForChild("BannerInfo"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local BaseEvent = require(script.Parent.QuestBase)

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name },
    Banner = script.Name,
    ClaimAllAllowed = true,

    -- Styling
    DisplayName = "Beginner's Path",
    Frame = "Outlined",
    Layout = script.Name,
    Content = script.Name,
    Background = script.Name,

    Descriptions = {
        [1] = {
            Text = "A permanent event for new players featuring a tutorial questline and beginner banner, providing resources and guidance!",
            Item = "BeginnerTicket"
        }
    },

    Permanent = true,
    Schedule = {
        {
            StartUpdate = -2,
            EndUpdate = -1
        }
    },

    MapName = "FlowerForest",
    Unit = "HinataEVO",
    Gradient = Colors.Gradients.Blue,
    Label = "Starter Event",
    HideQuests = true,
    LayoutOrder = -1000
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetBannerInfo(): number
    return BannerInfo.Banners[self.Banner] or {}
end

function Event:GetTotalSummons(): number
    local bannerInfo = self:GetBannerInfo()
    local quests = self:GetEventQuests()
    local bannerCurrency = bannerInfo.Currency or "Gem"
    local count = 0

    for _, questInfo in quests do
        local rewards = questInfo.Rewards or {}

        for _, rewardEntry in rewards do
            if rewardEntry.Asset == bannerCurrency then
                count += rewardEntry.Amount or 1
            end
        end
    end
    return count
end

function Event:GetSummonsLeft(playerData: {}?): number
    local playerQuests = self:GetPlayerQuestData(playerData)
    local bannerInfo = self:GetBannerInfo()
    local quests = self:GetEventQuests()
    local bannerCurrency = bannerInfo.Currency or "Gem"
    local count = 0

    for questId, questInfo in quests do
        local questData = playerQuests[questId] or {}
        if questData.Claimed then
            continue
        end

        local rewards = questInfo.Rewards or {}
        for _, rewardEntry in rewards do
            if rewardEntry.Asset == bannerCurrency then
                count += rewardEntry.Amount or 1
            end
        end
    end
    return count
end

function Event:GetSummonCurrencyAmount(playerData: {}?): number
    local playerData = playerData or {}
    local bannerInfo = self:GetBannerInfo()
    local bannerCurrency = bannerInfo.Currency or "Gem"

    local playerItemData = playerData.ItemData or {}
    local currencyData = playerItemData[bannerCurrency] or {}
    return currencyData.Amount or 0
end

function Event:IsBannerVisible(playerData: {}?)
    return self:GetSummonsLeft(playerData) > 0 or self:GetSummonCurrencyAmount(playerData) > 0
end

function Event:IsVisible(now: number?, currentUpdate: number, playerData: {}?)
    if not BaseEvent.IsVisible(self, now, currentUpdate) then
        return false
    end
    if RunService:IsClient() then
        return self:IsBannerVisible(playerData) or not self:IsCompleted(playerData)
    end
    return true
end

return Event
