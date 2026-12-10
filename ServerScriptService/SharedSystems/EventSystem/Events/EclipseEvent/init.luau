local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Types = require(ReplicatedStorage.Shared.Types)

const EXCHANGE_AMOUNT_REQUIRED = 150
const EXCHANGE_ITEMS = {
    RedemptionGriffithShard = "GriffithSilverEVOItem",
    SacrificeGriffithShard = "GriffithFemtoEVOItem"
}

local EclipseEvent = {}
EclipseEvent.__index = EclipseEvent

type EclipseEvent = typeof(setmetatable({} :: {}, EclipseEvent))
export type Class = EclipseEvent & EventClass.Class

function EclipseEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, EclipseEvent) :: Class
    setmetatable(EclipseEvent, EventClass)

    return self
end

function EclipseEvent.CanAccessEvent(self: Class, players: { Player }, queueData: Types.QueueData): (boolean, string?)
    for _, player in players do
        if not Nodes.HAS_QUEST:InvokeSelf(player, self.EventName, "Quest") then
            return false, `{player.Name} has not started this quest yet!`
        end
    end
    return true
end

-- Player Requests

--[[
    Talk to NPC to start quest, which gives base griffith, and tells you to play gamemode
    You play gamemode for shards
]]
function EclipseEvent.Request_StartQuest(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:Debounce("Request_StartQuest", 1) then
        return
    end

    -- local activeQuestline = playerClass:Get({"ActiveObtainmentQuestline"})
    --
    -- if activeQuestline and activeQuestline ~= self.EventName then
    -- playerClass:SendWarning("You already have an obtainment quest in progress!") return
    -- end

    if Nodes.HAS_QUEST:InvokeSelf(player, self.EventName, "Quest") then
        return
    end

    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if not currentGame then
        return
    end

    local parameters = currentGame:GetParameters()
    if parameters.MapName ~= "RedLake" then
        return
    end

    playerClass:SendSuccess(`You've started the Eclipse Quest!`)

    Nodes.QUEST_ADD:InvokeSelf(player, self.EventName, "Quest")

    local ids, entries = playerClass:AddReward("Griffith", 1, nil, {
        Source = { SourceType = self.EventName },
        RollShiny = true,
        IgnoreInventoryLimit = true,
        ForceLocked = true
    })
    playerClass:PromptObtainedRewards(entries)
end

--[[
    You can convert good/bad shards into good/bad giffith
]]
function EclipseEvent.Request_ExchangeSouls(self: Class, player: Player, transactionItem: string)
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:Debounce("ExchangeSoul", 1) then
        return
    end
    if not EXCHANGE_ITEMS[transactionItem] then
        return
    end

    if not playerClass:HasSufficientAsset(transactionItem, EXCHANGE_AMOUNT_REQUIRED) then
        playerClass:SendWarning(`You need {EXCHANGE_AMOUNT_REQUIRED} to exchange!`)
        return
    end

    local exchangedItem = EXCHANGE_ITEMS[transactionItem]
    if not playerClass:CanReceiveAsset(exchangedItem, 1) then
        playerClass:SendWarning(`You can't exchange due to inventory cap!`)
        return
    end

    playerClass:RemoveAsset("Item", transactionItem, EXCHANGE_AMOUNT_REQUIRED, { SourceType = self.EventName })

    local ids, entries = playerClass:AddReward(exchangedItem, 1, nil, { Source = { SourceType = self.EventName } })
    playerClass:PromptObtainedRewards(entries)
    playerClass:IncrementQuestObjective("GriffithExchangeSouls", 1)
    playerClass:IncrementStat(`Exchange{transactionItem}`, 1)
    playerClass:IncrementStat(`GriffithQuestCompleted`, 1)
end

return EclipseEvent
