local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local CreatorSpotlight = {}
CreatorSpotlight.__index = CreatorSpotlight

type CreatorSpotlight = typeof(setmetatable({} :: {}, CreatorSpotlight))
export type Class = CreatorSpotlight & EventClass.Class

function CreatorSpotlight.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, CreatorSpotlight) :: Class
    setmetatable(CreatorSpotlight, EventClass)

    return self
end

function CreatorSpotlight.OnStart(self: Class)
    EventClass.OnStart(self)

    --[[
        8/31/26
        - Changed sub quest rewards to be trait rerolls instead of event coins.
        - Award missing rerolls to players who completed quests before fix
    ]]
    self.ActiveMaid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(
        player: Player,
        playerClass: PlayerClasses.Class
    )
        if playerClass:Get({ "DataRepairs", "PhoenixCSFix" }) == 1 then
            return
        end

        playerClass:Set({ "DataRepairs", "PhoenixCSFix" }, 1)

        local questCategory = self:GetQuestCategory()
        local playerCategoryData = playerClass:GetQuestCategoryData(questCategory)
        local categoryQuestData = playerCategoryData and playerCategoryData.Quests
        if not categoryQuestData then
            return
        end

        local gaveReward = false

        for questName, questData in categoryQuestData do
            local questInfo = Information.Quests:GetQuestInfo(questCategory, questName)
            if not questInfo or not questData.Claimed then
                continue
            end

            local missingReward = questInfo.Rewards[1]
            playerClass:AddRewardEntry(missingReward)
            gaveReward = true
        end
        if gaveReward then
            playerClass:SendSuccess("Rewarded missing Trait Crystals from Creator Spotlight event!", 10)
        end
    end))
end

return CreatorSpotlight
