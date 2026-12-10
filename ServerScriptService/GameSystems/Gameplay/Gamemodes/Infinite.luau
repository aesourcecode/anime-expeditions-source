local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

local Infinite = {}
Infinite.__index = Infinite

type Infinite = typeof(setmetatable(
    {} :: {
        MapData: {
            ProgressionIndex: number
        },
        ActData: {
            ProgressionIndex: number,
            Waves: { [number]: GameClass.EnemyBatch }
        }
    },
    Infinite
))
export type Class = Infinite & GameClass.Class

function Infinite.new(params: GameClass.Parameters?, mapClass: {}?): Class
    local params: GameClass.Parameters = TableUtils.Merge(params or {}, {
        Difficulty = "Hard"
    })

    local self = setmetatable(GameClass.new(params, mapClass) :: any, Infinite) :: Class
    setmetatable(Infinite, GameClass)
    self:UpdateMapData()

    -- IM not sure about that, but it make sense if player left/crashed during inf run I
    -- think it can't be abused in inf runs, but im not sure
    self.PlayerGroup.PlayerRemoving:Connect(function(player)
        if not self:IsActive() then
            print("not active")
            return
        end
        if self.Settings.DontSaveCompletionForPlayer then
            return
        end -- idk man i dont need this!

        print("saving", player)
        self:SaveCompletionForPlayer(player, true)
        self:CollectStarQuestRewards(player)
    end)

    return self
end

function Infinite.InitializeSessionStats(self: Class, forcedStats: { [string]: number }?)
    local sessionStats = self:GetSessionStats()
    if next(sessionStats) then
        return
    end

    local gameStats = {
        MatchesPlayed = 0
    }

    for key, value in gameStats do
        gameStats[key] = forcedStats[key] or value
    end

    self.Replica:SetValues({ "SessionStats" }, gameStats)
end

-- Returns whether the game has another wave.
function Infinite.HasNextWave(self: Class): boolean
    local currentWave = self:GetWave() or 0
    local enemySpawnCount = self:GetWaveEnemySpawnCount(currentWave + 1) or 0
    return enemySpawnCount > 0
end

function Infinite.GetDisplayedRewards(
    self: Class,
    player: Player,
    isVictory: boolean,
    endInfo: {}?
): { Types.RewardEntry }
    return GameClass.GetDisplayedRewards(self, player, true, endInfo)
end

function Infinite.GetWaveEnemies(self: Class, waveIndex: number)
    local baseGroup: {} = self.Waves[1]
    local totalGroups = #self.Waves

    local waveProgress = ((waveIndex - 1) % #baseGroup) + 1
    local groupIndex = (math.floor((waveIndex - 1) / #baseGroup) % totalGroups) + 1

    local overrideGroup = self.Waves[groupIndex]
    local baseWave = baseGroup[waveProgress]
    local finalWave = (overrideGroup and overrideGroup[waveProgress]) or baseWave
    return finalWave
end

function Infinite.SaveCompletion(self: Class, isVictory: boolean)
    GameClass.SaveCompletion(self, true, nil, {})
end

function Infinite.SaveCompletionForPlayer(self: Class, player: Player, isVictory: boolean)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    GameClass.SaveCompletionForPlayer(self, player, isVictory)

    local wave = self:GetWave()
    local highestInfWave = playerClass:Get({ "Stats", "HighestInfWave" })
    if highestInfWave < wave then
        playerClass:Set({ "Stats", "HighestInfWave" }, wave)
    end
end

function Infinite.UpdateMapData(self: Class)
    GameClass.UpdateMapData(self)
    self:SetMaxWave(nil)
end

function Infinite.HasNextStage(self: Class)
    return false
end

function Infinite.GetWaveScaling(self: Class, wave: number?): number
    local wave = wave or self:GetWave()
    local jumpModifier = self.Scaling.WaveJump[1] + (self.Scaling.WaveJump[2] * (wave / self.Scaling.WaveJump[3]))
    local scalingFactor = self.Scaling.WaveScaling[1]
        + (self.Scaling.WaveScaling[2] * math.pow(wave, self.Scaling.WaveScaling[3]))
    return jumpModifier * scalingFactor
end

-- Adjust BattlepassExpDropRate & BattlepassGuaranteedTypes for Infinite.
function Infinite.CreateEnemy(self: Class, enemyInfo: EnemyClass.EnemyInfo?): EnemyClass.Class
    local enemyType = enemyInfo.Type or "Basic 1"
    local displayName = enemyInfo.Name or self:GetEnemyNameFromType(enemyType)
    local modelName = enemyInfo.ModelName or self:GetModelNameFromType(enemyType)

    local enemyInfo = TableUtils.Merge({
        ModelName = modelName,
        Name = displayName,

        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        GameClass = self,
        MapClass = self.MapClass,
        TimeManager = self.TimeManager,
        BattlepassExpDropRate = 0.05,
        BattlepassGuaranteedTypes = { "Boss" }
    }, enemyInfo) :: EnemyClass.EnemyInfo

    return EnemyClass.new(enemyInfo)
end

return Infinite
