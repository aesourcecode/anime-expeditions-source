local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local TutorialRewards = require(ServerScriptService.SharedSystems.TutorialSystem.TutorialRewards)
local TutorialPlayer = require(script.TutorialPlayer)
local TutorialDirector = require(script.TutorialDirector)

const MATCH = TutorialSteps.Match
const JOIN_TIMEOUT = 30
const START_DELAY = 3

-- First Story act with a loaned team. The match can't be lost and gives no stage rewards
-- or completion.
local Tutorial = {}
Tutorial.__index = Tutorial
setmetatable(Tutorial, GameClass)

type Tutorial = typeof(setmetatable({} :: {}, Tutorial))
export type Class = Tutorial & GameClass.Class

local function getTeam()
    local team = {}
    for slotIndex, asset in { MATCH.Unit, MATCH.FarmUnit } do
        team[slotIndex] = { Asset = asset, EquipmentData = {} }
    end
    return team
end

local function isPending(player: Player): boolean
    local playerClass = PlayerClasses[player]
    return playerClass ~= nil and TutorialSteps.IsMatchPending(playerClass:Get({ "Tutorial" }))
end

function Tutorial.new(params: GameClass.Parameters?): Class
    local self = GameClass.new(params, nil, Tutorial) :: any
    self.Maid:GiveTask(self.GameStarted:Connect(function()
        for _, player in self:GetPlayers() do
            self:StartDirector(player)
        end
    end))
    return self
end

function Tutorial.StartDirector(self: Class, player: Player)
    if not self:IsActive() or self.Ending or not self.GameMaid or not isPending(player) then
        return
    end
    local key = `TutorialDirector{player.UserId}`
    if self.GameMaid[key] then
        return
    end
    self.GameMaid[key] = TutorialDirector.new(self :: {}, player)
end

function Tutorial._CreateGamePlayer(self: Class, player: Player)
    local parameters = {
        StartingYen = self.Settings.StartingYen,
        UnitManagement = false,
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        TimeManager = self.TimeManager,
        GameClass = self :: index<index<index<GameClass.Class, "GamePlayers">, Player>, "GameClass">
    }
    return TutorialPlayer.new(player, parameters)
end

function Tutorial._AddGamePlayer(self: Class, player: Player)
    local gamePlayer = GameClass._AddGamePlayer(self, player)
    gamePlayer.HotbarClass:SetTeam(getTeam())
    gamePlayer:ToggleUnitManagement(false)
    self:StartDirector(player)
    return gamePlayer
end

-- No start vote: a new player has nothing equipped, and the loaned team is ready.
function Tutorial.PromptStartGameVote(self: Class): boolean
    local deadline = os.clock() + JOIN_TIMEOUT
    while #self:GetPlayers() == 0 and os.clock() < deadline do
        task.wait(0.25)
    end
    task.wait(START_DELAY)
    return true
end

function Tutorial.OnEnemyReachedBase(self: Class, enemy) end

function Tutorial.GetDisplayedRewards(self: Class, player: Player, isVictory: boolean, endInfo: {}?): ({}, {})
    local playerClass = PlayerClasses[player]
    if not isVictory or not playerClass or not isPending(player) then
        return {}, {}
    end

    Nodes.ADVANCE_TUTORIAL:FireSelf(player, TutorialSteps.Steps.MatchWon)
    local rewards = TutorialRewards.Grant(playerClass) or {}
    return rewards, rewards
end

function Tutorial.SaveCompletion(self: Class, isVictory: boolean, endInfo: {}?, requiredAssetInfo: {}) end

function Tutorial.HasNextStage(self: Class): boolean
    return false
end

function Tutorial.IsRestartDisabled(self: Class): boolean
    return true
end

function Tutorial.Request_Restart(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if playerClass then
        playerClass:SendWarning("You can't restart the tutorial!")
    end
end

function Tutorial.UpdateScaling(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Story"
    GameClass.UpdateScaling(self, parameters)
end

-- Story wave tables, cut to the first waves plus the act's boss wave.
function Tutorial.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Story"
    GameClass.UpdateMapData(self, parameters)

    local defaultWaves = self.Waves or (self.ActData and self.ActData.Waves)
    if not defaultWaves or #defaultWaves <= MATCH.MaxWave then
        return
    end

    local waves = table.clone(defaultWaves)
    local bossWave = table.remove(waves)
    while #waves > MATCH.MaxWave - 1 do
        table.remove(waves)
    end
    table.insert(waves, bossWave)
    self.Waves = waves
    self:SetMaxWave(#waves)
end

return Tutorial
