local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Types = require(ReplicatedStorage.Shared.Types)

local ShoQuestlineEvent = {}
ShoQuestlineEvent.__index = ShoQuestlineEvent

type ShoQuestlineEvent = typeof(setmetatable({} :: {}, ShoQuestlineEvent))
export type Class = ShoQuestlineEvent & EventClass.Class

function ShoQuestlineEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, ShoQuestlineEvent) :: Class
    setmetatable(ShoQuestlineEvent, EventClass)

    return self
end

function ShoQuestlineEvent.CanAccessEvent(
    self: Class,
    players: { Player },
    queueData: Types.QueueData
): (boolean, string?)
    for _, player in players do
        if not Nodes.HAS_QUEST:InvokeSelf(player, self.EventName, "Quest") then
            return false, `{player.Name} has not started this quest yet!`
        end
    end
    return true
end

-- function ShoQuestlineEvent.OnStart(self: Class) EventClass.OnStart(self)
--
--  self.ActiveMaid:GiveTask(Nodes.QUEST_CLAIMED:Connect(function(player: Player,
--  category: string, questName: string) if category ~= self.EventName then return end if
--  questName ~= "Quest" then return end
--
--      local playerClass = PlayerClasses[player]
--      if not playerClass then return end
--
--      playerClass:Set({"ActiveObtainmentQuestline"}, nil)
--  end)) end

function ShoQuestlineEvent.Request_StartQuest(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:Debounce("Request_StartQuest", 1) then
        return
    end

    if Nodes.HAS_QUEST:InvokeSelf(player, self.EventName, "Quest") then
        return
    end

    -- local activeQuestline = playerClass:Get({"ActiveObtainmentQuestline"}) if
    -- activeQuestline and activeQuestline ~= self.EventName then
    -- playerClass:SendWarning("You already have an obtainment quest in progress!") return
    -- end

    playerClass:SendSuccess("You've started tracking the Infernal-Cult!")
    -- playerClass:Set({"ActiveObtainmentQuestline"}, self.EventName)
    Nodes.QUEST_ADD:InvokeSelf(player, self.EventName, "Quest")
end

-- Claim Sho from turning in all Photos & Feathers
function ShoQuestlineEvent.Request_ClaimPhotoReward(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:Debounce("Request_ClaimPhotoReward", 1) then
        return
    end

    if not playerClass:HasSufficientAsset("TornPhoto", self.EventInfo.PhotoRequiredAmount) then
        playerClass:SendWarning("You do not have enough torn photos to turn in!")
        return
    end

    playerClass:TryRemoveItem("TornPhoto", self.EventInfo.PhotoRequiredAmount, { SourceType = self.EventName })

    local ids, entries = playerClass:AddReward("Sho", 1, nil, {
        Source = { SourceType = self.EventName },
        RollShiny = true,
        IgnoreInventoryLimit = true
    })
    playerClass:PromptObtainedRewards(entries)
    playerClass:IncrementQuestObjective("ShoExchangePhotos", 1)
    playerClass:IncrementStat("ShoPhotoClaimed", 1)
end

return ShoQuestlineEvent
