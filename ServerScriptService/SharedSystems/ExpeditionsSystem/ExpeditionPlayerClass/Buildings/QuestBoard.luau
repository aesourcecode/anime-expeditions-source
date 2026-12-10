local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)
local ExpeditionsInfo = Information.Expeditions

local BaseBuilding = require(script.Parent.BaseBuilding)

local QuestBoard = {}
QuestBoard.__index = QuestBoard

export type Class = BaseBuilding.Class & typeof(QuestBoard)

function QuestBoard.new(player: Player)
    local self = setmetatable(BaseBuilding.new(player, script.Name) :: any, QuestBoard) :: Class
    setmetatable(QuestBoard, BaseBuilding)

    self:Initialize()
    return self
end

function QuestBoard.Initialize(self: Class)
    self:TryReset()
end

function QuestBoard.OnUpgraded(self: Class, newUpgrade: number) end

function QuestBoard.CompletedObjective(self: Class, objective: string, ...)
    if not self[`On{objective}Completed`] then
        return
    end

    self[`On{objective}Completed`](self, ...)
end

function QuestBoard.OnQuestCompleted(self: Class)
    self:TryReset()
    self:AddMilestoneExp(Information.Expeditions.Milestones.QuestMilestoneReward)
end

function QuestBoard.OnExpeditionCompleted(self: Class)
    self:TryReset()
    self:AddMilestoneExp(Information.Expeditions.Milestones.GamemodeMilestoneReward)
end

function QuestBoard.AddMilestoneExp(self: Class, progress: number)
    if not progress or not Utils:VerifyNumber(progress) then
        return
    end

    self:TryReset()
    self.PlayerClass:AddExpeditionQuestExp(progress)
end

function QuestBoard.ResetQuests(self: Class)
    local questCategory = Information.Expeditions.Milestones.QuestCategory
    Nodes.QUEST_RESET_CATEGORY:InvokeSelf(self.Player, questCategory)
end

function QuestBoard.TryReset(self: Class)
    local currentResetKey = Information.Expeditions.Milestones:GetResetKey()
    local lastResetKey = self.PlayerClass:Get({ "ExpeditionData", "Buildings", self.BuildingName, "LastResetKey" }) or 0
    if lastResetKey >= currentResetKey then
        return
    end

    self.PlayerClass:SetValues({ "ExpeditionData", "Buildings", self.BuildingName }, {
        Exp = 0,
        Milestone = 0,
        ClaimedMilestones = {},
        LastResetKey = currentResetKey
    })
    self:ResetQuests()
end

function QuestBoard.ClaimMilestone(self: Class, milestone: number, shouldPrompt: boolean?): { Types.RewardEntry }?
    self:TryReset()

    local rewards = ExpeditionsInfo:GetMilestoneRewards(milestone)
    if not rewards then
        return
    end

    local currentMilestone = self.PlayerClass:GetExpeditionQuestMilestone()
    assert(currentMilestone >= milestone, `Milestone not unlocked yet`)

    local claimedMilestones = self.PlayerClass:Get({
        "ExpeditionData",
        "Buildings",
        self.BuildingName,
        "ClaimedMilestones"
    }) or {}
    local key = `Milestone{milestone}`
    if claimedMilestones[key] then
        self.PlayerClass:SendWarning(`You have already claimed this Milestone!`)
        return
    end

    self.PlayerClass:ReconcileSet({ "ExpeditionData", "Buildings", self.BuildingName, "ClaimedMilestones", key }, true)
    self.PlayerClass:IncrementQuestObjective("ClaimExpeditionQuestBoardMilestone", 1, {
        Milestone = milestone
    })
    self.PlayerClass:AddRewardEntries(rewards, false, shouldPrompt ~= false)

    return rewards
end

function QuestBoard.ClaimAllMilestones(self: Class)
    local milestoneCount = ExpeditionsInfo.Milestones.MilestoneMaxLevel
    local currentMilestone = math.min(self.PlayerClass:GetExpeditionQuestMilestone(), milestoneCount)
    local claimedMilestones = self.PlayerClass:Get({
        "ExpeditionData",
        "Buildings",
        self.BuildingName,
        "ClaimedMilestones"
    }) or {}
    local totalRewards = {}

    for milestone = 1, currentMilestone do
        local key = `Milestone{milestone}`
        if claimedMilestones[key] then
            continue
        end
        if not ExpeditionsInfo:GetMilestoneRewards(milestone) then
            continue
        end

        local givenRewards = self:ClaimMilestone(milestone, false)
        if givenRewards then
            TableUtils.MutExtend(totalRewards, givenRewards)
        end
    end

    if #totalRewards > 0 then
        self.PlayerClass:PromptObtainedRewardSlots(totalRewards)
    else
        self.PlayerClass:SendWarning(`You don't have any available Milestones to claim!`)
    end
end

-- Same thing as BountyBoard's RollBountyQuest, i want to convert this to use a server
-- Node remote instead of repeating ourselves
function QuestBoard.RollQuest(self: Class, categoryData: { [any]: any, Quests: {} }, excludeQuestName: string): string?
    local questCategory = Information.Expeditions.Milestones.QuestCategory
    local pool = Information.Quests.Quests[questCategory]
    if not pool then
        return
    end

    -- exclusion quests
    local usedQuests = { [excludeQuestName] = true, CompleteAll = true }
    for otherQuestName in categoryData.Quests do
        usedQuests[otherQuestName] = true
    end

    local candidates = {}
    for poolQuestName, poolQuestInfo in pool do
        if poolQuestInfo.Special then
            continue
        end
        if poolQuestInfo.MinimumLevel and self.PlayerClass:GetPlayerLevel() < poolQuestInfo.MinimumLevel then
            continue
        end
        if usedQuests[poolQuestName] then
            continue
        end
        table.insert(candidates, poolQuestName)
    end

    if #candidates == 0 then
        return
    end

    return candidates[math.random(1, #candidates)]
end
-- Same thing as BountyBoard's RerollBounty, same comment as above
function QuestBoard.RerollQuest(self: Class, questName: string)
    if not self.PlayerClass:Debounce("RerollQuest", 0.2) then
        self.PlayerClass:SendWarning(`Please wait before doing that again!`)
        return
    end

    local questCategory = Information.Expeditions.Milestones.QuestCategory
    local questInfo = Information.Quests:GetQuestInfo(questCategory, questName)
    if not questInfo then
        warn("Quest not found", "questCategory", questCategory, "questName", questName)
        return
    end

    local categoryData = self.PlayerClass:GetQuestCategoryData(questCategory)
    local currentQuestData = categoryData and categoryData.Quests[questName]
    if not currentQuestData then
        warn("Current quest data not found", questName)
        return
    end
    if currentQuestData.Claimed then
        warn("Quest already claimed", questName)
        return
    end
    if currentQuestData.Completed then
        warn("Quest already completed", questName)
        self.PlayerClass:SendWarning(`You have this quest completed!`)
        return
    end

    local cost = Information.Expeditions.Milestones:GetQuestRerollCost()
    local source: Types.RewardSource = { SourceType = "QuestBoardReroll", SourceSku = questName }

    if not self.PlayerClass:TryRemoveItem("Gold", cost, source) then
        warn("Failed to remove gold", cost)
        self.PlayerClass:SendWarning(`You need {cost} Gold to reroll this bounty!`)
        return
    end

    local layoutOrder = currentQuestData.LayoutOrder

    local newQuestName = self:RollQuest(categoryData, questName)
    if not newQuestName then
        self.PlayerClass:AddItem("Gold", cost)
        warn("Failed to roll quest", questName)
        return
    end

    local newQuestData = Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
    newQuestData.LayoutOrder = layoutOrder

    self.PlayerClass.Replica:Set({ "QuestData", questCategory, "Quests", questName }, nil)
    self.PlayerClass.Replica:Set({ "QuestData", questCategory, "Quests", newQuestName }, newQuestData)
end

return QuestBoard
