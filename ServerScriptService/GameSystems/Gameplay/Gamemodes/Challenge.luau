local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ChallengeClass = require(ServerScriptService.SharedSystems.ChallengeSystem.ChallengeClass)
local EventClass = require(ServerScriptService.SharedSystems.EventSystem.EventClass)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local TypeParameters = {
    Daily = {
        MaxWave = 20
    },
    Weekly = {
        MaxWave = 25
    }
}

local Challenge = {}
Challenge.__index = Challenge

type Challenge = typeof(setmetatable(
    {} :: {
        ChallengeClass: ChallengeClass.Class,
        ChallengeType: string,
        ChallengeIndex: number,

        MapData: {
            ProgressionIndex: number
        },
        ActData: {
            ProgressionIndex: number,
            Waves: { [number]: GameClass.EnemyBatch }
        }
    },
    Challenge
))
export type Class = Challenge & GameClass.Class

function Challenge.new(params: GameClass.Parameters?): Class
    local params = params or {}

    local challengeType = params.ChallengeType
    local challengeIndex = params.ChallengeIndex
    local challengeClass = ChallengeClass.Get()
    local challengeInfo = challengeClass.Replica.Data[challengeType][challengeIndex] or {}
    params.ChallengeStartTime = os.time()
    params.Modifiers = challengeInfo.Modifiers or {}

    local self = setmetatable(GameClass.new(params) :: any, Challenge) :: Class
    setmetatable(Challenge, GameClass)

    self.ChallengeIndex = challengeIndex
    self.ChallengeType = challengeType
    self.ChallengeClass = challengeClass
    self.ChallengeInfo = challengeInfo
    self.Resistances = challengeInfo.Resistances

    self:UpdateMapData()
    return self
end

-- Override GameClass.GetModifiers
function Challenge.GetModifiers(self: Class): { [string]: number }
    local parameters = self:GetParameters()
    return parameters.Modifiers or {}
end

-- Override GameClass.GetResistances
function Challenge.GetResistances(self: Class): { [string]: number }
    return self.Resistances
end

-- Extend GameClass.UpdateMapData to force Story gamemode + extend waves
function Challenge.UpdateMapData(self: Class)
    local parameters = self:GetParameters()

    GameClass.UpdateMapData(
        self,
        TableUtils.Merge(parameters, {
            Gamemode = "Story"
        })
    )

    -- Extend waves for Daily/Weekly challenges
    local challengeType = parameters.ChallengeType
    local typeParameters = TypeParameters[challengeType] or {}
    local defaultWaves = self.ActData.Waves
    local maxWave = typeParameters.MaxWave or #defaultWaves

    if maxWave ~= #defaultWaves then
        local modifiedWaves = table.clone(defaultWaves)
        local bossWave = table.remove(modifiedWaves)

        while #modifiedWaves < maxWave - 1 do
            table.insert(modifiedWaves, modifiedWaves[#modifiedWaves - 1])
        end
        table.insert(modifiedWaves, bossWave)
        self.Waves = modifiedWaves
    else
        self.Waves = defaultWaves
    end
    self:SetMaxWave(#self.Waves)
end

-- Extend GameClass.GetBuffedRewardEntries to add WeekendEvent boost for Regular
-- challenges
function Challenge.GetBuffedRewardEntries(
    self: Class,
    player: Player,
    rewardEntries: { Types.RewardEntry }
): { Types.RewardEntry }
    local buffedEntries = GameClass.GetBuffedRewardEntries(self, player, rewardEntries)
    local parameters = self:GetParameters()

    local challengeBoost = Nodes.EVENT_GET_GLOBAL_BOOST:InvokeSelf("ChallengeRewardBoost") or 0
    if challengeBoost > 0 then
        local weekendEvent: EventClass.Class = Nodes.EVENT_GET:InvokeSelf("WeekendEvent")
        local eventInfo = weekendEvent:GetEventInfo()

        local allowedChallengeTypes = eventInfo.AllowedChallengeTypes
        local challengeType = parameters.ChallengeType
        if table.find(allowedChallengeTypes, challengeType) then
            eventInfo:GetBuffedRewardEntries(buffedEntries)
        end
    end
    return buffedEntries
end

function Challenge.SaveAttempt(self: Class, player: Player, isVictory: boolean)
    if isVictory then
        local parameters = self:GetParameters()
        local challengeStartTime = parameters.ChallengeStartTime
        self.ChallengeClass:SaveAttempt(player, self.ChallengeType, self.ChallengeIndex, challengeStartTime)
    end
end

function Challenge.GetDisplayedRewards(self: Class, player: Player, isVictory: boolean, endInfo: {}?)
    local parameters = self:GetParameters()
    local challengeStartTime = parameters.ChallengeStartTime

    if
        not self.ChallengeClass:CanAttempt(player, self.ChallengeType, self.ChallengeIndex, challengeStartTime, true)
    then
        return GameClass.GetDisplayedRewards(self, player, false, endInfo)
    end

    self:SaveAttempt(player, isVictory, endInfo)
    return GameClass.GetDisplayedRewards(self, player, isVictory, endInfo)
end

function Challenge.IsRestartDisabled(self: Class)
    return self:GetCurrentGameState() == "Victory"
end

function Challenge.Next(self: Class) end
function Challenge.SetNextParameters(self: Class) end

function Challenge.HasNextStage(self: Class)
    return false
end

function Challenge.VerifyAllPlayersCanPlay(self: Class)
    return true
end

return Challenge
