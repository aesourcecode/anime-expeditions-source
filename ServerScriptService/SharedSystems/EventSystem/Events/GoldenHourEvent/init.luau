local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local GoldenHourEvent = {}
GoldenHourEvent.__index = GoldenHourEvent

type GoldenHourEvent = typeof(setmetatable({} :: {}, GoldenHourEvent))
export type Class = GoldenHourEvent & EventClass.Class

function GoldenHourEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, GoldenHourEvent) :: Class
    setmetatable(GoldenHourEvent, EventClass)

    return self
end

function GoldenHourEvent.OnStart(self: Class)
    EventClass.OnStart(self)

    for _, activeGame in Nodes.GET_ACTIVE_GAMES:InvokeSelf() do
        self:AddBoostToGame(activeGame)
    end
    self.ActiveMaid:GiveTask(Nodes.GAME_STARTED:Connect(function(newGame: GameClass.Class)
        self:AddBoostToGame(newGame)
    end))
end

-- dont actually need this nvm
function GoldenHourEvent.VerifyGameParameters(self: Class, parameters: GameClass.Parameters): boolean
    local queueData = self.EventInfo:GetBoostedQueueData()
    for key, value in queueData do
        if parameters[key] ~= value then
            return false
        end
    end
    return true
end

function GoldenHourEvent.CanPlayerReceiveRewards(self: Class, player: Player): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end
    return self.EventInfo:CanPlayerReceiveRewards(playerClass.Replica.Data)
end

function GoldenHourEvent.GivePlayerRewards(self: Class, player: Player, gameClass: GameClass.Class)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local currentSeed = self.EventInfo:GetSeed()
    self:SetPlayerEventData(player, { "LastClaimedSeed" }, currentSeed)

    local source = { SourceType = self.EventName }
    for _, rewardEntry in self.EventInfo.LootTable do
        local rolledEntry = playerClass:RollRewardEntry(rewardEntry)
        if rolledEntry then
            local gamePlayer = gameClass and gameClass:GetGamePlayer(player)
            if gamePlayer then
                gamePlayer:AddRewardDrop(rolledEntry, source)
            else
                playerClass:AddRewardEntry(rolledEntry, nil, source)
            end
        end
    end
end

function GoldenHourEvent.AddBoostToGame(self: Class, gameClass: GameClass.Class)
    local parameters = gameClass:GetParameters()
    if not self:VerifyGameParameters(parameters) then
        return
    end

    self.ActiveMaid:GiveTask(gameClass.Maid:GiveTask(gameClass.GameGetRewards:Connect(function(
        player: Player,
        isVictory: boolean,
        endInfo: {}?
    )
        if not isVictory then
            return
        end
        if not self:CanPlayerReceiveRewards(player) then
            return
        end
        self:GivePlayerRewards(player, gameClass)
    end)))
end

return GoldenHourEvent
