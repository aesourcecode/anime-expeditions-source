local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BaseEvent = require(script.Parent.BaseInfiniteEvent)
local CreatorSpotlightInfo = require(ReplicatedStorage.Shared.Information.Events.CreatorSpotlight)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local SpotlightPlayer =
    require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Event.CreatorSpotlight.CreatorSpotlightPlayer)

local CreatorSpotlight = {}
CreatorSpotlight.__index = CreatorSpotlight
setmetatable(CreatorSpotlight, BaseEvent)

type CreatorSpotlight = typeof(setmetatable({} :: {}, CreatorSpotlight))

export type Class = CreatorSpotlight & BaseEvent.Class

local Settings = {
    StartingYen = 1000
}

function CreatorSpotlight.new(params: GameClass.Parameters?): Class
    local self = setmetatable(BaseEvent.new(params) :: any, CreatorSpotlight) :: Class
    setmetatable(CreatorSpotlight, BaseEvent)

    self:SetParameters(params)
    self:UpdateMapData()

    self.GameCreated:Connect(function()
        for player, gamePlayer in self.GamePlayers do
            self:ApplyStarterHotbar(gamePlayer)
        end
    end)

    return self
end

function CreatorSpotlight.VerifyUnitEquipped(self: Class)
    return true
end

function CreatorSpotlight.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    local parameters = parameters or self:GetParameters()
    local mapData = Information.Maps:GetMapData(parameters.Gamemode, parameters.EventId) or {}
    local actData = Information.Maps:GetActData(parameters.Gamemode, parameters.EventId, parameters.ActName) or {}

    self.MapData = mapData
    self.ActData = actData
    self.Waves = actData.Waves or mapData.Waves

    self:SetMaxWave(nil)
    self:UpdateScaling(TableUtils.Merge(parameters, { Gamemode = "Infinite" }))
    self:ConnectResistances()
    self:SetupModifiers()
    self:SetSettings(Settings)
end

-- CreatorSpotlight only rewards for first x completions
function CreatorSpotlight.GetStageRewards(self: Class, player: Player): { Types.RewardEntry }
    local parameters = self:GetParameters()
    local gamePlayerClass = self:GetGamePlayer(player)
    local mapPath = gamePlayerClass and gamePlayerClass.PlayerClass:GetMapDataPath(parameters)
    local mapData = mapPath and gamePlayerClass.PlayerClass:Get(mapPath) or {}
    local clearCount = mapData and mapData.ClearCount
    if clearCount and clearCount >= 10 then
        return {}
    end
    return GameClass.GetStageRewards(self, player)
end

function CreatorSpotlight.GetEventInfo(self: Class): {}
    return CreatorSpotlightInfo
end

-- Buy a random unit & place into hotbar.
function CreatorSpotlight.Request_BuyRandomUnit(self: Class, player: Player)
    local gamePlayer = self:GetGamePlayer(player)
    if not gamePlayer then
        return
    end

    if not gamePlayer.PlayerClass:Debounce("BuyRandomUnit", 0.2) then
        gamePlayer.PlayerClass:SendWarning(`Please wait before trying again!`)
        return
    end

    local hasEmptySlot = gamePlayer.HotbarClass:GetEmptyIndex()
    if not hasEmptySlot then
        gamePlayer.PlayerClass:SendWarning(`You're hotbar is full!`)
        return
    end

    local eventInfo = self:GetEventInfo()

    local excludedUnits = {}
    for unitName in Information.Units do
        if not gamePlayer:IsPlacementLimitAllowed(unitName) then
            table.insert(excludedUnits, unitName)
        end
    end

    local unitName = UnitUtils:GetRandomUnit({
        Update = Information.Update,
        RarityChances = eventInfo:GetRarityChances(),
        ExcludedUnits = excludedUnits,
        ForceEvolution = true
    })
    if not unitName then
        gamePlayer.PlayerClass:SendWarning(`Could not get random unit!`)
        return
    end

    local purchaseCount = gamePlayer.Replica.Data.UnitPurchaseCount or 0
    local randomUnitCost = eventInfo:GetRandomUnitCost(purchaseCount)
    if not gamePlayer:HasSufficientYen(randomUnitCost) then
        gamePlayer.PlayerClass:SendWarning(`You don't have enough Yen!`)
        return
    end

    local unitData = gamePlayer:GetMockUnitData(unitName)
    local itemId, itemData = gamePlayer.HotbarClass:AddItem(unitData)
    if not itemId then
        gamePlayer.PlayerClass:SendWarning(`Your hotbar is full!`)
        return
    end

    gamePlayer.Replica:Set({ "UnitPurchaseCount" }, purchaseCount + 1)
    gamePlayer:RemoveYen(randomUnitCost)
end

-- Remove a unit from hotbar
function CreatorSpotlight.Request_TrashUnit(self: Class, player: Player, slotIndex: string)
    local gamePlayer = self:GetGamePlayer(player)
    if not gamePlayer then
        return
    end

    local slotIndex = tostring(slotIndex)
    if not GeneralUtils:VerifyString(slotIndex) then
        return
    end

    gamePlayer.HotbarClass:ClearSlot(slotIndex)
end

function CreatorSpotlight._AddGamePlayer(self: Class, player: Player)
    local gamePlayer = GameClass._AddGamePlayer(self, player)
    self:ApplyStarterHotbar(gamePlayer)
    return gamePlayer
end

function CreatorSpotlight._CreateGamePlayer(self: Class, player: Player)
    local parameters = {
        StartingYen = self.Settings.StartingYen,
        UnitManagement = false,
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        TimeManager = self.TimeManager,
        GameClass = self :: index<index<index<GameClass.Class, "GamePlayers">, Player>, "GameClass">
    }
    return SpotlightPlayer.new(player, parameters)
end

function CreatorSpotlight.ApplyStarterHotbar(self: Class, gamePlayer)
    local hotbarInfo = CreatorSpotlightInfo.HotbarInfo
    gamePlayer.HotbarClass:SetTeam(hotbarInfo)
    gamePlayer.Replica:Set({ "UnitPurchaseCount" }, 0)
    gamePlayer:ToggleUnitManagement(false)
end

return CreatorSpotlight
