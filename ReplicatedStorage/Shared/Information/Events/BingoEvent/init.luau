local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local BaseEvent = require(script.Parent.QuestBase)

const AVAILABLE_GAMEMODES = { "Story", "Infinite", "Challenge", "Mastery", "Raid", "Portal", "TowerOfGod", "BossRush" }
const EVENT_GAMEMODES = { "Summer2026Event" }
local formattedGamemodeList = {}

for _, gamemode in AVAILABLE_GAMEMODES do
    table.insert(formattedGamemodeList, `$Gamemode_{gamemode}`)
end
for _, eventId in EVENT_GAMEMODES do
    table.insert(formattedGamemodeList, `$Event_{eventId}`)
end

export type RewardEntry = {
    Asset: string,
    Amount: number
}

-- PlayerData.EventData.BingoEvent
export type EventData = {
    BoardId: number, -- goes up each time the board resets after a full clear
    FilledSpots: { [string]: true }, -- stamped spots on the board, numbered 1-25
    ClaimedRows: { [string]: true }, -- row bingo rewards already claimed, "1" to "5"
    ClaimedColumns: { [string]: true }, -- column bingo rewards already claimed, "1" to "5"
    BoardsCompleted: number -- how many times the player cleared a full board
}

local Event = {
    DataKey = script.Name,
    Version = 1,

    ProgressDisplay = "Progress",
    QuestCategories = { script.Name },

    DisplayName = "Kitsune Bingo",
    Frame = "Arcade",
    Layout = script.Name,
    Content = script.Name,
    Background = "ElementalWeather",

    Descriptions = {
        [1] = {
            Text = "Defeat enemies to earn Stamps, then spend them to fill spots on your bingo board. Fill rows, columns, and the full board for bonus rewards!"
        },
        [2] = {
            Text = `Stamps drop in the following gamemodes: {table.concat(formattedGamemodeList, ", ")}`,
            Item = "SparkleBingoStamp"
        }
    },

    Schedule = {
        {
            StartUpdate = 2,
            EndUpdate = 4
        }
    },

    Gradient = Colors.Gradients.KitsuneRed,
    Label = "Bingo Event",
    Unit = "Sparkle",
    -- HideQuests = true, -- quests only show inside the bingo event page, not the global
    -- quest menu

    LayoutOrder = 10,

    BoardSize = 5, -- BoardSize * BoardSize bingo grid
    QuestRerollCost = 1000,
    StampSpendOptions = { 1, 25 }, -- how many Stamps the player can spend per button press
    StampAsset = "SparkleBingoStamp",
    StampEnemyChance = 0.04,
    StampPity = 2500,
    AvailableGamemodes = TableUtils.Extend(AVAILABLE_GAMEMODES, EVENT_GAMEMODES),

    -- rolled once per spot when a Stamp fills it in
    BingoSpotRewards = {
        { Asset = "SparkleBingoReward", Amount = 1 }
    } :: { RewardEntry },

    -- same rewards for finishing row 1-5 or column 1-5
    BingoLineRewards = {
        { Asset = "SparkleBingoSpecialReward", Amount = 1 }
    } :: { RewardEntry },

    -- always grants Sparkle when the board is full, with the base shiny chance applied on
    -- top (normal Sparkle if the roll misses)
    BoardCompletionRewards = {
        -- { Asset = "Sparkle", Amount = 1 },
    } :: { RewardEntry }
}
Event.__index = BaseEvent
setmetatable(Event, Event)

function Event:GetRewardPreview(_playerData: {}?): {}
    local rewardDict = {}
    local rewards = {}

    local function addEntries(entries)
        if not entries then
            return
        end
        for _, rewardEntry in entries do
            if rewardEntry.Asset then
                rewardDict[rewardEntry.Asset] = true
            end
        end
    end

    addEntries(self.BingoLineRewards)
    addEntries(self.BingoSpotRewards)
    addEntries(self.BoardCompletionRewards)

    for assetName in rewardDict do
        table.insert(rewards, { Asset = assetName })
    end
    return rewards
end

function Event:IsSpotFilled(filledSpots: { [string | number]: true }?, spotIndex: number): boolean
    if not filledSpots then
        return false
    end

    local spotKey = tostring(spotIndex)
    return filledSpots[spotKey] == true or filledSpots[spotIndex] == true
end

function Event:IsRowComplete(filledSpots: { [string | number]: true }?, rowIndex: number): boolean
    local rowStart = (rowIndex - 1) * self.BoardSize + 1

    for offset = 0, self.BoardSize - 1 do
        if not self:IsSpotFilled(filledSpots, rowStart + offset) then
            return false
        end
    end

    return true
end

function Event:IsColumnComplete(filledSpots: { [string | number]: true }?, columnIndex: number): boolean
    for rowIndex = 1, self.BoardSize do
        local spotIndex = (rowIndex - 1) * self.BoardSize + columnIndex
        if not self:IsSpotFilled(filledSpots, spotIndex) then
            return false
        end
    end

    return true
end

function Event:IsLineClaimed(claimedLines: { [string | number]: true }?, lineIndex: number): boolean
    if not claimedLines then
        return false
    end

    local lineKey = tostring(lineIndex)
    return claimedLines[lineKey] == true or claimedLines[lineIndex] == true
end

function Event:GetSlotCount(): number
    return self.BoardSize * self.BoardSize
end

function Event:GetSlotIndex(rowIndex: number, columnIndex: number): number
    return (rowIndex - 1) * self.BoardSize + columnIndex
end

function Event:GetRowIndex(slotIndex: number): number
    return math.ceil(slotIndex / self.BoardSize)
end

function Event:GetColumnIndex(slotIndex: number): number
    return (slotIndex - 1) % self.BoardSize + 1
end

function Event:IsValidStampSpend(stampAmount: number): boolean
    for _, option in self.StampSpendOptions do
        if option == stampAmount then
            return true
        end
    end
    return false
end

function Event:GetFilledSpotCount(playerData: {}?): number
    local eventData = self:GetEventData(playerData)
    if not eventData then
        return 0
    end

    local filledSpots = eventData.FilledSpots
    local count = 0
    local spotCount = self:GetSlotCount()

    for spotIndex = 1, spotCount do
        if self:IsSpotFilled(filledSpots, spotIndex) then
            count += 1
        end
    end

    return count
end

function Event:GetMaxProgress(_playerData: {}?): number
    return self:GetSlotCount()
end

function Event:GetProgress(playerData: {}?): number
    return self:GetFilledSpotCount(playerData)
end

function Event:IsBoardFull(filledSpots: { [string | number]: true }?): boolean
    local spotCount = self:GetSlotCount()

    for spotIndex = 1, spotCount do
        if not self:IsSpotFilled(filledSpots, spotIndex) then
            return false
        end
    end

    return true
end

return Event
