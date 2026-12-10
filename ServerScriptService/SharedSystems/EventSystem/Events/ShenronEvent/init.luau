local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local ShenronEvent = {}
ShenronEvent.__index = ShenronEvent

type ShenronEvent = typeof(setmetatable({} :: {}, ShenronEvent))
export type Class = ShenronEvent & EventClass.Class

function ShenronEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, ShenronEvent) :: Class
    setmetatable(ShenronEvent, EventClass)

    return self
end

-- Extend EventClass.SetupEventQuests to update quest data for online players when new
-- chapter becomes available.
function ShenronEvent.SetupEventQuests(self: Class)
    local questCategories = EventClass.SetupEventQuests(self)

    self.ActiveMaid:GiveTask(task.spawn(function()
        local maxChapter = self.EventInfo.MaxChapter

        for chapter = 1, maxChapter do
            local now = os.time()
            local isUnlocked = self.EventInfo:IsChapterUnlocked(chapter, now, Information.Update)
            if isUnlocked then
                continue
            end

            local unlockTime = self.EventInfo:GetChapterUnlockTime(chapter, now, Information.Update)
            local timeLeft = unlockTime - now
            task.wait(timeLeft + 1)

            for _, playerClass in PlayerClasses do
                local success, result = pcall(function()
                    for _, questCategory in questCategories do
                        self:ReconcilePlayerQuests(playerClass, questCategory)
                    end
                end)
                if not success then
                    warn(result)
                end
            end
        end
    end))
    return questCategories
end

-- Extends EventClass.GetDefaultCategoryData to filter out locked chapter quests
function ShenronEvent.GetDefaultCategoryData(self: Class, playerClass: PlayerClasses.Class, questCategory: string?)
    local categoryData = EventClass.GetDefaultCategoryData(self, playerClass, questCategory)
    local questCategory = questCategory or self:GetQuestCategory()
    local categoryQuests = self:GetQuests(questCategory)
    local unlockedDict = {}

    for questName, questInfo in categoryQuests do
        local chapterIndex = questInfo.Chapter
        if not chapterIndex then
            warn(`Chapter not found for quest {questName}`)
            continue
        end

        local isChapterUnlocked = unlockedDict[chapterIndex]
        if isChapterUnlocked == nil then
            isChapterUnlocked = self.EventInfo:IsChapterUnlocked(chapterIndex, os.time(), Information.Update)
            unlockedDict[chapterIndex] = isChapterUnlocked
        end
        if not isChapterUnlocked then
            categoryData.Quests[questName] = nil
        end
    end

    categoryData.Version = self:GetVersion()
    return categoryData
end

function ShenronEvent.IsWishAvailable(self: Class, player: Player): boolean
    local playerClass = PlayerClasses[player]
    return self.EventInfo:IsWishAvailable(playerClass.Replica.Data)
end

function ShenronEvent.GetWishOrbsLeft(self: Class, player: Player): number
    local playerClass = PlayerClasses[player]
    return self.EventInfo:GetWishOrbsLeft(playerClass.Replica.Data)
end

-- Grant unbound trait to the selected unit
function ShenronEvent.Request_Wish(self: Class, player: Player, unitId: unknown)
    local playerClass = PlayerClasses[player]
    if not playerClass:Debounce("ShenronSelectWish", 1) then
        return
    end

    local unitData = playerClass:GetUnitData(unitId)
    assert(unitData, `invalid unitId {unitId}`)

    if not self:IsWishAvailable(player) or not playerClass:IsUnitManagementAllowed() then
        playerClass:SendWarning("You can't claim a wish right now!")
        return
    end

    if unitData.Trait == "Unbound" then
        playerClass:SendWarning("That unit already has the Unbound trait!")
        return
    end

    local unitName = unitData.Asset
    local unitInfo = Information:GetAsset(unitName)
    if not unitInfo then
        return
    end

    local upgradeInfo = unitInfo.UpgradeInfo or {}
    local placementStats = upgradeInfo[0] or {}
    local tags = placementStats.Tags or {}
    if not table.find(tags, "DBZCategory") then
        playerClass:SendWarning("That unit isn't allowed to receive this wish!")
        return
    end

    local oldUnitData = TableUtils.Copy(unitData, true)
    playerClass:ReconcileSet({ "EventData", self.EventInfo.DataKey, "ClaimedWish" }, os.time())
    playerClass:IncrementStat(self.EventInfo.DataKey .. "Wish", 1)
    playerClass:SetValues({ "UnitData", unitId }, {
        Trait = "Unbound",
        ShenronWish = os.time()
    })

    -- Grant the mount before waiting for the client cutscene to finish.
    playerClass:AddReward("ShenronDragon")

    Nodes.CLOSE_ALL_MENUS:FireClient(player)
    playerClass:QueueCutscenes({ { SceneId = "ShenronCutscene" } }, true)
    playerClass:SendSuccess("Received Fierce Dragon mount!")
    Nodes.PROMPT_EVOLVE_UNIT_CUTSCENE:FireClient(player, oldUnitData, unitData)
end

return ShenronEvent
