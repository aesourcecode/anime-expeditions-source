local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local formatNumber = require(ReplicatedStorage.FusionPackage.Utils.formatNumber)

local SummerFishingEvent = {}
SummerFishingEvent.__index = SummerFishingEvent

type SummerFishingEvent = typeof(setmetatable({} :: {}, SummerFishingEvent))
export type Class = SummerFishingEvent & EventClass.Class

function SummerFishingEvent.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, SummerFishingEvent) :: Class
    setmetatable(SummerFishingEvent, EventClass)

    return self
end

function SummerFishingEvent.GetPlayerFishingRank(self: Class, player: Player)
    return self:GetPlayerEventData(player, { "Rank" }) or 1
end

function SummerFishingEvent.GetPlayerFishingExp(self: Class, player: Player)
    return self:GetPlayerEventData(player, { "Exp" }) or 0
end

function SummerFishingEvent.AddFishingExp(self: Class, player: Player, exp: number)
    local currentRank = self:GetPlayerFishingRank(player)
    local currentExp = self:GetPlayerFishingExp(player)
    local currentMaxExp = Information.FishingRodInfo.FishingRanks:GetMaxExpForRank(currentRank)
    local exp = exp or 1

    if not currentRank or not currentExp or not currentMaxExp then
        return
    end

    local newExp = currentExp + exp
    local newRank = currentRank
    local playerClass = PlayerClasses[player]

    while true do
        local rankMaxExp = Information.FishingRodInfo.FishingRanks:GetMaxExpForRank(newRank)
        if not rankMaxExp then
            exp = 0
            break
        end

        if newExp < rankMaxExp then
            break
        end

        newExp -= rankMaxExp
        newRank += 1
        currentMaxExp = rankMaxExp

        self:GivePlayerRankRewards(player, newRank)
    end
    self:SetPlayerEventData(player, nil, { Rank = newRank, Exp = newExp })
    playerClass:SendItemNotification("FishingRankEXP", exp)
end

function SummerFishingEvent.GivePlayerRankRewards(self: Class, player: Player, newRank: number)
    local rankInfo = newRank and Information.FishingRodInfo.FishingRanks.Ranks[newRank]
    if not rankInfo then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if rankInfo.Title and not playerClass:HasTitle(rankInfo.Title) then
        playerClass:AddTitle(rankInfo.Title)
    end
end

function SummerFishingEvent.GetEventBoost(self: Class, player: Player): number
    local currentRank = self:GetPlayerFishingRank(player)
    return Information.FishingRodInfo.FishingRanks:GetEventBoostFromRank(currentRank)
end

function SummerFishingEvent.GetBoostedAmount(self: Class, player: Player, amount: number): number
    return math.floor(amount * (1 + self:GetEventBoost(player) / 100))
end

function SummerFishingEvent.GrantAdditionalCurrency(self: Class, player: Player): number
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return 0
    end

    local cap = self:GetCurrencyCap(player)
    if not cap then
        return 0
    end

    local resetInterval = self.EventInfo.ResetInterval or 86400
    local tracker = playerClass:GetCounterTracker(self.EventName)
    local given = (tracker and tracker.Count) or 0

    if given >= cap then
        return 0
    end

    local bonus = self:GetAdditionalCurrency(player)
    bonus = math.min(bonus, cap - given)
    if bonus <= 0 then
        return 0
    end

    playerClass:AddCounterTracker(self.EventName, resetInterval, bonus)
    playerClass:SendSuccess(
        `You gained {formatNumber(bonus)} Sand Dollars from your fishing rank! ({formatNumber(given + bonus)}/{formatNumber(
            cap
        )})`
    )
    playerClass:AddReward("SummerCurrency", bonus, nil, { Source = { SourceType = self.EventName } })

    return bonus
end

function SummerFishingEvent.GetAdditionalCurrencyGiven(self: Class, player: Player): number
    return self:GetPlayerEventData(player, { "AdditionalCurrencyGiven" }) or 0
end

function SummerFishingEvent.GetAdditionalCurrency(self: Class, player: Player): number
    local currentRank = self:GetPlayerFishingRank(player)
    return Information.FishingRodInfo.FishingRanks:GetAdditionalCurrencyForRank(currentRank)
end

function SummerFishingEvent.GetCurrencyCap(self: Class, player: Player): number
    local currentRank = self:GetPlayerFishingRank(player)
    return Information.FishingRodInfo.FishingRanks:GetCurrencyCapForRank(currentRank)
end

function SummerFishingEvent.ConnectGame(self: Class, gameClass: GameClass.Class)
    local disabledGamemodes = self.EventInfo.DisabledGamemodes
    local gameParams = gameClass:GetParameters()
    if table.find(disabledGamemodes, gameParams.Gamemode) then
        return
    end

    self.ActiveMaid:GiveTask(gameClass.GameEnded:Connect(function(isVictory: boolean)
        if not isVictory then
            return
        end

        for _, player in gameClass:GetPlayers() do
            self:GrantAdditionalCurrency(player)
        end
    end))
end

-- NPC

function SummerFishingEvent.OnStart(self: Class)
    EventClass.OnStart(self)

    self.ActiveMaid:GiveTask(task.spawn(function()
        for _, activeGame in Nodes.GET_ACTIVE_GAMES:InvokeSelf() do
            self:ConnectGame(activeGame)
        end
    end))
    self.ActiveMaid:GiveTask(Nodes.GAME_STARTED:Connect(function(newGame: GameClass.Class)
        self:ConnectGame(newGame)
    end))

    self:SpawnNPC()
end

function SummerFishingEvent.OnEnd(self: Class)
    EventClass.OnEnd(self)
    self:DespawnNPC()
end

function SummerFishingEvent.SpawnNPC(self: Class)
    if self.Area or not self:IsActive() then
        return
    end

    self.Dialogue = script.Dialogue:Clone()
    self.Dialogue.Name = self.EventName
    self.Dialogue.Parent = ReplicatedStorage.Dialogue

    self.Area = script.NPCZone:Clone()
    self.Area.Name = self.EventName
    self.Area.Parent = workspace:WaitForChild("NPCZones")

    self.Zone = script.ZoneVFX:Clone()
    self.Zone.Parent = workspace:WaitForChild("Lobby", 999)
end

function SummerFishingEvent.DespawnNPC(self: Class)
    if self.Dialogue then
        self.Dialogue:Destroy()
    end
    if self.Area then
        self.Area:Destroy()
    end
    if self.Zone then
        self.Zone:Destroy()
    end
    self.Dialogue = nil
    self.Area = nil
    self.Zone = nil
end

return SummerFishingEvent
