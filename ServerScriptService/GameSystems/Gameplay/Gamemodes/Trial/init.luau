local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitTrials = require(ReplicatedStorage.Shared.Information.UnitTrials)

local TrialPlayer = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Trial.TrialPlayer)

export type Parameters = GameClass.Parameters & {
    TrialUnit: string
}

local Trial = {}
Trial.__index = Trial

type Trial =
    GameClass.Class
    & typeof(setmetatable(
        {} :: {
            MapData: {
                ProgressionIndex: number
            },
            ActData: {
                ProgressionIndex: number,
                Waves: { [number]: GameClass.EnemyBatch }
            }
        },
        Trial
    ))
export type Class = Trial

function Trial.new(params: Parameters): Class
    local self = setmetatable(GameClass.new(params) :: any, Trial) :: Class
    setmetatable(Trial, GameClass)

    -- Call again using new overridden version
    self:SetParameters(params)
    self:UpdateMapData()

    return self
end

function Trial.UpdateMapData(self: Class)
    local mapData = self:GetTrialMapData()
    self.MapData = mapData
    self.ActData = mapData
    self.Waves = mapData.Waves

    self:SetMaxWave(self.Waves and #self.Waves)
    self:UpdateScaling()
    self:ConnectResistances()
    self:SetupModifiers()
end

-- Extend GameClass.UpdateScaling to force Trial gamemode scaling
function Trial.UpdateScaling(self: Class, parameters: Parameters?)
    local parameters = parameters or self:GetParameters()
    local forcedParameters = TableUtils.Copy(parameters, true)
    forcedParameters.Gamemode = "Trial"
    local mapData = self:GetTrialMapData(forcedParameters)
    local scaling = Information.Maps:GetMapScaling(forcedParameters)
    local scalingType = scaling and scaling.MapInfo and scaling.MapInfo.Type
    -- A dedicated sheet row always takes priority over a content fallback.
    if mapData.ScalingTrialUnit and scalingType ~= forcedParameters.TrialUnit then
        forcedParameters.Type = mapData.ScalingTrialUnit
    end
    return GameClass.UpdateScaling(self, forcedParameters)
end

function Trial.GetTrialMapData(self: Class, parameters: Parameters?): {}
    local parameters = parameters or self:GetParameters()
    local mapData = UnitTrials:GetTrialMapData(parameters.TrialUnit)
    assert(mapData, `Trial map not found for unit {parameters.TrialUnit}`)

    return mapData
end

function Trial.GetTrialInfo(self: Class, parameters: Parameters?): UnitTrials.TrialInfo
    local parameters = parameters or self:GetParameters()
    local trialInfo = UnitTrials:GetTrialInfo(parameters.TrialUnit)
    assert(trialInfo, `Trial info not found for unit {parameters.TrialUnit}`)
    assert(trialInfo.Enabled ~= false, "This trial is not available yet")

    return trialInfo
end

function Trial.GetBaseMapData(self: Class, parameters: Parameters?): {}
    local trialMapData = self:GetTrialMapData()
    return Information.Maps:GetMapData(trialMapData.MapType, trialMapData.MapName) or {}
end

function Trial.GetEnemyTypes(self: Class)
    local baseMapData = self:GetBaseMapData()
    local trialMapData = self:GetTrialMapData()
    local baseEnemyTypes = baseMapData.EnemyTypes or {}
    local trialEnemyTypes = trialMapData.EnemyTypes or {}
    return TableUtils.Merge(baseEnemyTypes, trialEnemyTypes)
end

function Trial.GetEnemyInfoFromType(self: Class, enemyType: string)
    local trialMapData = self:GetTrialMapData()
    local trialEnemyTypes = trialMapData.EnemyTypes or {}
    local enemyInfo = trialEnemyTypes[enemyType]

    if not enemyInfo then
        local baseMapData = self:GetBaseMapData()
        local baseEnemyTypes = baseMapData.EnemyTypes or {}
        enemyInfo = baseEnemyTypes[enemyType]
    end
    return enemyInfo
end

function Trial.GetTrialUnit(self: Class): string?
    local params = self:GetParameters() or {}
    return params.TrialUnit
end

function Trial.GetDisplayedRewards(self: Class, player: Player, isVictory: boolean, endInfo: {}?): { Types.RewardEntry }
    local displayedRewards = GameClass.GetDisplayedRewards(self, player, isVictory, endInfo)
    if not isVictory then
        return displayedRewards
    end
    local trialUnit = self:GetTrialUnit()
    local trialInfo = self:GetTrialInfo()
    local trialMapData = self:GetTrialMapData()

    local trialRewards = Nodes.QUEST_SERVER_CLAIM:InvokeSelf(player, "Unit", trialUnit, nil, true) or {}
    for _, quest in trialInfo.AutoClaimQuests or trialMapData.AutoClaimQuests or {} do
        local category, questName = quest[1], quest[2]
        local questRewards = Nodes.QUEST_SERVER_CLAIM:InvokeSelf(player, category, questName, nil, true)
        if questRewards then
            trialRewards = TableUtils.Extend(trialRewards, questRewards)
        end
    end
    return TableUtils.Extend(displayedRewards, trialRewards)
end

-- Override GameClass.GetModifiers to use Tournament modifiers
function Trial.GetModifiers(self: Class): { [string]: number }
    local trialInfo = self:GetTrialInfo()
    return trialInfo.GameModifiers
end

-- Override GameClass.GetResistances to use Tournament resistances
function Trial.GetResistances(self: Class): { [string]: number }
    local trialInfo = self:GetTrialInfo()
    return trialInfo.EnemyResistances
end

-- // Internal
function Trial.ResetPlayers(self: Class)
    GameClass.ResetPlayers(self)
    local trialInfo = self:GetTrialInfo()
    for _, gamePlayer in self.GamePlayers do
        gamePlayer.HotbarClass:SetTrial(trialInfo)
    end
end

function Trial._CreateGamePlayer(self: Class, player: Player): TrialPlayer.Class
    local trialUnit = self:GetTrialUnit()
    if
        not UnitTrials:RequiresQuest(trialUnit)
        and Information.Quests:GetQuestInfo("Unit", trialUnit)
        and not Nodes.HAS_QUEST:InvokeSelf(player, "Unit", trialUnit)
    then
        Nodes.QUEST_ADD:InvokeSelf(player, "Unit", trialUnit)
    end

    local parameters: TrialPlayer.Parameters = {
        StartingYen = self.Settings.StartingYen,
        UnitManagement = false,
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        TimeManager = self.TimeManager,
        GameClass = self
    }
    return TrialPlayer.new(player, parameters)
end

return Trial
