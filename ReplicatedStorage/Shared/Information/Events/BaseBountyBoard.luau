local BaseEvent = require(script.Parent.QuestBase)

-- Shared info for Bounty Board style events (a board of quest cards on the BountyBoard
-- page). Inherit with table.clone, then set DataKey, QuestCategories and styling. The
-- board itself (slots, rarities, reset time, claim limit) comes from the event's quest
-- category info. Set RerollCost to allow rerolling bounties for Gold.
local Event = {
    Version = 0,

    ProgressDisplay = "Progress",
    ProgressText = "Bounties Left",

    -- Styling
    DisplayName = "Bounty Board",
    Frame = "Wood",
    Layout = "BountyBoard",
    Content = "BountyBoard",
    Background = "Default",

    Schedule = {},
    Label = "Bounty Event",
    HideQuests = true
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetBountyRerollCost(): number?
    return self.RerollCost
end

-- With a claim limit, progress is bounties claimed this reset, otherwise bounties on the
-- board that are claimed
function Event:GetProgress(playerData: {}?): number
    if self:GetEventQuestCategoryInfo().ResetTimeCompletionLimit then
        local questData = playerData and playerData.QuestData or {}
        local categoryData = questData[self.QuestCategories[1]] or {}
        return categoryData.ClaimedAmount or 0
    end
    return BaseEvent.GetProgress(self, playerData)
end

function Event:GetMaxProgress(playerData: {}?): number
    return self:GetEventQuestCategoryInfo().ResetTimeCompletionLimit or BaseEvent.GetMaxProgress(self, playerData)
end

return Event
