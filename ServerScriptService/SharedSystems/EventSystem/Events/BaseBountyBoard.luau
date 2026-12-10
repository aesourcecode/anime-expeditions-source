local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local Types = require(ReplicatedStorage.Shared.Types)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local EventClass = require("../EventClass")

-- Shared logic for Bounty Board style events, inherit with
-- `return require(script.Parent.BaseBountyBoard)`. The board is driven by the event's
-- quest category info and event info: Rarities: weights used when rolling a bounty
-- ResetTimeCompletionLimit: claimed bounties are replaced with new rolls until the limit
-- (unset keeps them claimed until reset) RerollCost (event info): Gold to reroll a bounty
-- (unset disables rerolling)
local BaseBountyBoard = {}
BaseBountyBoard.__index = BaseBountyBoard

type BaseBountyBoard = typeof(setmetatable({} :: {}, BaseBountyBoard))
export type Class = BaseBountyBoard & EventClass.Class

function BaseBountyBoard.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, BaseBountyBoard) :: Class
    setmetatable(BaseBountyBoard, EventClass)

    return self
end

function BaseBountyBoard.OnStart(self: Class)
    EventClass.OnStart(self)

    self.ActiveMaid:GiveTask(Nodes.BOUNTY_BOARD_REROLL_QUEST:Connect(function(
        player: Player,
        questName: string,
        skipMythic: boolean?
    )
        self:RerollBounty(player, questName, skipMythic)
    end))

    self.ActiveMaid:GiveTask(Nodes.QUEST_CLAIMED:Connect(function(player: Player, category: string, questName: string)
        if category ~= self:GetQuestCategory() then
            return
        end
        self:ReplaceClaimedBounty(player, questName)
    end))
end

function BaseBountyBoard.SetupEventQuests(self: Class)
    local questCategories = self:GetQuestCategories()

    for _, questCategory in questCategories do
        local categoryInfo = Information.Quests:GetCategoryInfo(questCategory)
        if not categoryInfo then
            -- Load and replicate the quest pool from this event's own Quests folder
            local eventDirectory = self:GetDirectory()
            local questDirectory = eventDirectory:FindFirstChild("Quests")
            local categoryModule = questDirectory and questDirectory:FindFirstChild(questCategory)
            if not categoryModule then
                continue
            end

            local success, result = pcall(require, categoryModule)
            if not success then
                warn(result)
                continue
            end

            self.ActiveMaid:GiveTask(Information.Quests:ReplicateCategory(questCategory, result))
        end

        -- Boards reset/assign themselves via ResetTime (+ a CategoryHandler when the
        -- category has one)
    end
end

function BaseBountyBoard.RollBountyQuest(self: Class, categoryData: {}, excludeQuestName: string): string?
    local category = self:GetQuestCategory()
    local categoryInfo = Information.Quests:GetCategoryInfo(category)
    local pool = Information.Quests.Quests[category]
    if not pool then
        return
    end

    local usedQuests = {}
    for otherQuestName in categoryData.Quests do
        if otherQuestName ~= excludeQuestName then
            usedQuests[otherQuestName] = true
        end
    end

    local lootPlan = LootPlan.newSingle()
    for rarity, info in categoryInfo.Rarities do
        lootPlan:AddLoot(rarity, info.Weight)
    end
    local rolledRarity = lootPlan:GetRandomLoot()

    local candidates = {}
    for poolQuestName, poolQuestInfo in pool do
        if poolQuestInfo.Rarity == rolledRarity and not usedQuests[poolQuestName] then
            table.insert(candidates, poolQuestName)
        end
    end

    if #candidates == 0 then
        for poolQuestName in pool do
            if not usedQuests[poolQuestName] then
                table.insert(candidates, poolQuestName)
            end
        end
    end
    if #candidates == 0 then
        return
    end

    return candidates[math.random(1, #candidates)]
end

-- Puts newQuestName in questName's board slot
function BaseBountyBoard.SwapBounty(
    self: Class,
    playerClass: PlayerClasses.Class,
    categoryData: {},
    questName: string,
    newQuestName: string
)
    local category = self:GetQuestCategory()
    playerClass.Replica:Set({ "QuestData", category, "Quests", questName }, nil)
    playerClass.Replica:Set(
        { "QuestData", category, "Quests", newQuestName },
        Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
    )

    local questOrder = categoryData.QuestOrder or {}
    local slotIndex = table.find(questOrder, questName)
    if slotIndex then
        playerClass.Replica:Set({ "QuestData", category, "QuestOrder", slotIndex }, newQuestName)
    end
end

function BaseBountyBoard.ReplaceClaimedBounty(self: Class, player: Player, questName: string)
    local category = self:GetQuestCategory()
    local categoryInfo = Information.Quests:GetCategoryInfo(category)
    local limit = categoryInfo.ResetTimeCompletionLimit
    if not limit then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local categoryData = playerClass:GetQuestCategoryData(category)
    if not categoryData or not categoryData.Quests[questName] then
        return
    end

    local maxQuests = categoryInfo.MaxQuests or 5
    local claimedAmount = playerClass:Get({ "QuestData", category, "ClaimedAmount" }) or 0
    if claimedAmount > limit - maxQuests then
        return
    end

    local newQuestName = self:RollBountyQuest(categoryData, questName)
    if not newQuestName then
        return
    end

    self:SwapBounty(playerClass, categoryData, questName, newQuestName)
end

function BaseBountyBoard.RerollBounty(self: Class, player: Player, questName: string, skipMythic: boolean?)
    -- The reroll request isn't tied to an event, so only a board that allows rerolls and
    -- owns this quest handles it
    local cost = self.EventInfo:GetBountyRerollCost()
    local category = self:GetQuestCategory()
    local questInfo = Information.Quests:GetQuestInfo(category, questName)
    if not cost or not questInfo then
        return
    end
    if questInfo.Rarity == "Mythic" and skipMythic == false then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not playerClass:Debounce("RerollBounty", 0.2) then
        playerClass:SendWarning(`Please wait before doing that again!`)
        return
    end

    local categoryData = playerClass:GetQuestCategoryData(category)
    local currentQuestData = categoryData and categoryData.Quests[questName]
    if not currentQuestData then
        return
    end
    if currentQuestData.Claimed then
        return
    end
    if currentQuestData.Completed then
        playerClass:SendWarning(`You have this quest completed!`)
        return
    end

    local source: Types.RewardSource = { SourceType = "BountyReroll", SourceSku = questName }
    if not playerClass:TryRemoveItem("Gold", cost, source) then
        playerClass:SendWarning(`You need {cost} Gold to reroll this bounty!`)
        return
    end

    local newQuestName = self:RollBountyQuest(categoryData, questName)
    if not newQuestName then
        playerClass:AddItem("Gold", cost)
        return
    end

    self:SwapBounty(playerClass, categoryData, questName, newQuestName)
end

return BaseBountyBoard
