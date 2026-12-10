local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)
local replicaToken = ReplicaService.Token(`CalendarData`)

export type Properties = {
    CalendarKey: string,
    Calendar: Calendar?,
    Replicates: boolean?
}
export type Reward = {
    [number]: { Types.RewardEntry }
}
export type Calendar = {
    DisplayName: string?,

    Rewards: { Reward },
    RewardInterval: number?,
    EndTime: number?,
    StartTime: number?,
    Repeatable: boolean?
}

local Calendar = {}
Calendar.__index = Calendar

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        Calendar: Calendar,

        Maid: Maid.Class
    },
    Calendar
))

function Calendar.new(props: Properties): Class
    local self = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                CalendarKey = props.CalendarKey
            }
        }),
        Calendar = props.Calendar or {},
        Replicates = props.Replicates,

        Maid = Maid.new()
    }, Calendar) :: Class

    if props.Replicates then
        self.Replica:Set({ "Calendar" }, self.Calendar)
    end

    self.Maid:GiveTask(task.spawn(function()
        local currentDay = self:GetDay()
        local isActive = self:IsActive()

        while true do
            local newDay = self:GetDay()
            isActive = self:IsActive()

            if isActive and currentDay ~= newDay then
                self:UpdateAllPlayers()
            end

            currentDay = newDay
            task.wait(if isActive then 1 else 5)
        end
    end))

    return self
end

function Calendar.GetCalendarKey(self: Class): string
    return self.Replica.Data.CalendarKey
end

function Calendar.GetRewardInterval(self: Class): number
    return self.Calendar.RewardInterval or 86400
end

function Calendar.SetCalendar(self: Class, calendarInfo: Calendar)
    self.Calendar = calendarInfo

    if self.Replicates then
        self.Replica:Set({ "Calendar" }, calendarInfo)
    end
end

function Calendar.GetDay(self: Class, currentTime: number?): number
    local rewardInterval = self:GetRewardInterval()
    local currentTime = currentTime or os.time()
    return math.floor(currentTime / rewardInterval)
end

function Calendar.GetDisplayName(self: Class)
    return self.Calendar.DisplayName or self:GetCalendarKey()
end

function Calendar.IsRepeatable(self: Class): boolean?
    return self.Calendar.Repeatable
end

-- Returns whether or not the Calendar is active, defined from StartTime and EndTime.
function Calendar.IsActive(self: Class): boolean
    local now = os.time()

    if self.Calendar.StartTime and now < self.Calendar.StartTime then
        return false
    end
    if self.Calendar.EndTime and now > self.Calendar.EndTime then
        return false
    end

    local calendarKey = self:GetCalendarKey()
    for _, eventInfo in Information.Events do
        if eventInfo.Calendar == calendarKey and not eventInfo:IsActive(now, Information.Update) then
            return false
        end
    end
    return true
end

-- Returns the Player's Calendar Data
function Calendar.GetCalendarData(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local calendarKey = self:GetCalendarKey()
    return playerClass:Get({ "CalendarData", calendarKey }) or {}
end

-- Returns the Player's Calendar Reward History
function Calendar.GetRewardHistory(self: Class, player: Player): { [string]: boolean }
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local calendarKey = self:GetCalendarKey()
    return playerClass:Get({ "CalendarData", calendarKey, "Rewards" }) or {}
end

-- Returns the last time the Player's Calendar rewards were incremented
function Calendar.GetLastRewardTime(self: Class, player: Player): number
    local calendarKey = self:GetCalendarKey()
    local playerClass = PlayerClasses[player]
    return playerClass:Get({ "CalendarData", calendarKey, "LastTime" }) or 0
end

-- Resets the player's unlocked and claimed reward history
function Calendar.ResetRewardHistory(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local calendarKey = self:GetCalendarKey()
    playerClass:ReconcileSet({ "CalendarData", calendarKey, "Rewards" }, {})
    playerClass:SendSuccess(`Your {self:GetDisplayName()} Calendar has been reset!`)

    if self:HasRewardInvervalPassed(player) then
        self:IncrementRewardIndex(player)
    end
end

-- Returns whether or not the player has already claimed the specified reward
function Calendar.IsRewardClaimed(self: Class, player: Player, rewardIndex: number): boolean
    local rewardHistory = self:GetRewardHistory(player)
    assert(rewardHistory, `Unable to retrieve reward history for player {player}`)

    local calendarKey = self:GetCalendarKey()
    return rewardHistory[tostring(rewardIndex)] == true
end

-- Returns whether or not the player has unlocked the specified reward
function Calendar.IsRewardClaimable(self: Class, player: Player, rewardIndex: number): boolean
    local rewardHistory = self:GetRewardHistory(player)
    assert(rewardHistory, `Unable to retrieve reward history for player {player}`)

    local calendarKey = self:GetCalendarKey()
    return rewardHistory[tostring(rewardIndex)] == false
end

-- Mark the specified reward as claimed in the player's reward history
function Calendar.SetRewardClaimed(self: Class, player: Player, rewardIndex: number)
    local playerClass = PlayerClasses[player]
    local calendarKey = self:GetCalendarKey()
    playerClass:ReconcileSet({ "CalendarData", calendarKey, "Rewards", tostring(rewardIndex) }, true)
end

-- Returns whether or not the player's Calendar rewards should be incremented
function Calendar.HasRewardInvervalPassed(self: Class, player: Player): boolean
    local lastRewardTime = self:GetLastRewardTime(player)
    local lastDay = self:GetDay(lastRewardTime)
    local currentDay = self:GetDay()

    return lastDay ~= currentDay
end

-- Returns the player's last unlocked reward index
function Calendar.GetCurrentRewardIndex(self: Class, player: Player): number
    local rewardHistory = self:GetRewardHistory(player)
    local lastIndex = 0

    for rewardIndex in rewardHistory do
        lastIndex = math.max(lastIndex, tonumber(rewardIndex) :: number)
    end
    return lastIndex
end

-- Returns whether or not the player has more rewards to unlock on the Calendar
function Calendar.HasUnlockableReward(self: Class, player: Player): boolean
    local rewardIndex = self:GetCurrentRewardIndex(player)
    local totalRewardCount = #(self.Calendar.Rewards or {})
    return rewardIndex < totalRewardCount
end

-- Returns whether or not the player has more rewards to claim on the Calendar
function Calendar.HasClaimableReward(self: Class, player: Player): boolean
    local rewardHistory = self:GetRewardHistory(player)

    for rewardIndex, isClaimed in rewardHistory do
        if not isClaimed then
            return true
        end
    end
    return false
end

function Calendar.ShouldReset(self: Class, player: Player): boolean?
    if not self:IsRepeatable() then
        return
    end
    if self:HasUnlockableReward(player) then
        return
    end
    if self:HasClaimableReward(player) then
        return
    end
    if not self:HasRewardInvervalPassed(player) then
        return
    end

    return true
end

-- Unlocks the next Calendar reward for the specified player
function Calendar.IncrementRewardIndex(self: Class, player: Player)
    if not self:IsActive() then
        return
    end

    local calendarKey = self:GetCalendarKey()
    local rewardIndex = self:GetCurrentRewardIndex(player)

    if self:HasUnlockableReward(player) then
        local playerClass = PlayerClasses[player]
        playerClass:ReconcileSet({ "CalendarData", calendarKey, "Rewards", tostring(rewardIndex + 1) }, false)
        playerClass:ReconcileSet({ "CalendarData", calendarKey, "LastTime" }, os.time())
        playerClass:SendSuccess(`You've unlocked a new {self:GetDisplayName()} Calendar reward!`)
    elseif self:ShouldReset(player) then
        self:ResetRewardHistory(player)
    end
end

function Calendar.UpdateAllPlayers(self: Class)
    for player, playerClass in PlayerClasses do
        if self:HasRewardInvervalPassed(player) then
            self:IncrementRewardIndex(player)
        end
    end
end

function Calendar.CanRecieveReards(self: Class, player: Player, rewardIndex: number): boolean
    local playerClass = PlayerClasses[player]
    local rewards = self.Calendar.Rewards[rewardIndex]

    for _, reward in rewards do
        local itemName = reward.Asset
        local itemAmount = reward.Amount or 1

        if not playerClass:CanReceiveAsset(itemName, itemAmount) then
            return false
        end
    end

    return true
end

function Calendar.ClaimReward(self: Class, player: Player, rewardIndex: number)
    local totalRewardCount = #(self.Calendar.Rewards or {})
    local calendarKey = self:GetCalendarKey()
    assert(
        Utils:VerifyNumber(rewardIndex, 1, totalRewardCount, true),
        `Player {player} sent an invalid rewardIndex {rewardIndex}`
    )

    local playerClass = PlayerClasses[player]
    local rewards = self.Calendar.Rewards[rewardIndex]

    if not self:IsActive() then
        playerClass:SendWarning(`This calendar isn't available right now!`)
        return false
    end

    if self:IsRewardClaimed(player, rewardIndex) then
        playerClass:SendWarning(`You already claimed this reward!`)
        return false
    end

    if not self:IsRewardClaimable(player, rewardIndex) then
        playerClass:SendWarning(`You can't claim this reward yet!`)
        return false
    end

    if not self:CanRecieveReards(player, rewardIndex) then
        playerClass:SendWarning(`Unable to exceed inventory limit!`)
        return false
    end

    self:SetRewardClaimed(player, rewardIndex)
    playerClass:SendSuccess(`Successfully claimed calendar reward!`)

    if self:ShouldReset(player) then
        self:ResetRewardHistory(player)
    end

    local source: Types.RewardSource = {
        SourceType = "Calendar",
        SourceSku = self:GetCalendarKey()
    }
    playerClass:PromptObtainedRewardSlots(rewards)
    return Nodes.GRANT_REWARDS:InvokeSelf(player, rewards, nil, source)
end

function Calendar.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    setmetatable(self :: any, nil)
    table.clear(self :: any)
end

return Calendar
