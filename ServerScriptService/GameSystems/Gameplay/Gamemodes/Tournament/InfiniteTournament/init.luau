local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TournamentsInfo = require(ReplicatedStorage.Shared.Information.Tournaments)
local Types = require(ReplicatedStorage.Shared.Types)

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local InfiniteGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Infinite)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

local GAME_DURATION = 60 * 15

local BasePlayer = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Tournament.InfiniteTournament.BasePlayer)

local Tournament = {}
Tournament.__index = Tournament
setmetatable(Tournament, InfiniteGamemode)

type Tournament = typeof(setmetatable(
    {} :: {
        MapData: {
            ProgressionIndex: number
        },
        ActData: {
            ProgressionIndex: number,
            Waves: { [number]: GameClass.EnemyBatch }
        },
        TournamentClass: TournamentClass.Class
    },
    Tournament
))
export type Class = Tournament & InfiniteGamemode.Class

function Tournament.new(params: GameClass.Parameters?): Class
    local tournamentId = params.TournamentId
    local tournament = TournamentClass.Get(tournamentId)
    local tournamentInfo = tournament:GetTournamentInfo()

    local newParams = TableUtils.Reconcile(TableUtils.Merge(tournamentInfo, {}), params)
    local self = setmetatable(InfiniteGamemode.new(newParams) :: any, Tournament) :: Class

    self.TournamentClass = tournament

    if tournamentInfo.IsTraitless then
        self.GameModifiers:AddModifier("Traitless")
    end

    local appliedFor: Player? = nil
    local function applyTournamentParameters(player: Player)
        if appliedFor == player then
            return
        end
        appliedFor = player

        local bracketData = tournament.Parameters:GetPlayerTournamentData(player)
        local bracketName = bracketData and bracketData.BracketName

        local seed = (tournamentInfo.BracketSeed and bracketName)
                and TournamentsInfo:GetBracketSeed(bracketName, tournamentInfo.Season, tournamentInfo.Seed)
            or tournamentInfo.Seed
        local prevSeed = (tournamentInfo.BracketSeed and bracketName)
                and TournamentsInfo:GetBracketSeed(bracketName, tournamentInfo.Season - 1, tournamentInfo.PrevSeed)
            or tournamentInfo.PrevSeed

        local modifiers = TournamentsInfo:ComputeModifiers(tournamentInfo, seed, prevSeed)
        local resistances = TournamentsInfo:ComputeResistances(tournamentInfo, seed)

        local newParams = TableUtils.Reconcile(
            TableUtils.Merge(tournamentInfo, {
                Modifiers = modifiers,
                Resistances = resistances
            }),
            params
        )
        self:SetParameters(newParams)
        self:ConnectResistances()
        self:SetupModifiers()
    end

    self.GamePlayerAdded:Connect(function(gamePlayer)
        local host = self:GetHost()
        if host then
            if gamePlayer.Player == host then
                applyTournamentParameters(host)
            end
            return
        end

        if not appliedFor then
            applyTournamentParameters(gamePlayer.Player)
        end
    end)

    local startSeason = tournament.Parameters:GetCurrentSeason()
    self.GameEnded:Connect(function(isVictory: boolean, endInfo: {})
        local wave = self:GetWave()
        local players = self:GetPlayers()
        local finalWaveTime = math.max(0, self.TimeManager.Time - self.LastWaveStartTime)
        tournament:SubmitGameScore(players, wave, finalWaveTime, startSeason)
    end)

    self:UpdateMapData()
    -- self:SetEndTime(GAME_DURATION, true)

    return self
end

-- Returns whether all players can start the game
function Tournament.VerifyAllPlayersCanStart(self: Class)
    if not self.TournamentClass then
        return false
    end

    if self.TournamentClass.VerifyAccess then
        local success, reason = self.TournamentClass:VerifyAccess(self:GetPlayers())
        if not success then
            self:SendWarning(reason)
            return false
        end
    end

    return true
end

-- Override GameClass.GetModifiers to use Tournament modifiers
function Tournament.GetModifiers(self: Class): { [string]: number }
    local parameters = self:GetParameters()
    return parameters.Modifiers or {}
end

-- Override GameClass.GetResistances to use Tournament resistances
function Tournament.GetResistances(self: Class): { [string]: number }
    local parameters = self:GetParameters()
    return parameters.Resistances or {}
end

-- Override GameClass.UpdateScaling
function Tournament.UpdateScaling(self: Class)
    local parameters = table.clone(self:GetParameters() :: any)
    local tournamentId = self.TournamentClass:GetIdentifier()
    parameters.Type = tournamentId
    local scalingInfo: Types.MapScaling = Information.Maps:GetMapScaling(parameters)
    self.Scaling = scalingInfo
end

-- Override GameClass.GetMapScaling
function Tournament.GetMapScaling(self: Class): number
    local tournamentId = self.TournamentClass:GetIdentifier()
    local mapIndex = tonumber(string.split(tournamentId, "_")[2]) or 1
    local baseScaling = self.Scaling.Map[1] or 1
    local indexScaling = self.Scaling.Map[2] or 0
    return baseScaling * math.pow(mapIndex, indexScaling)
end

-- Override GameClass.GetWaveScaling to change scaling formula
function Tournament.GetWaveScaling(self: Class, wave: number?): number
    local wave = wave or self:GetWave()
    local jumpModifier = self.Scaling.WaveJump[1] + (self.Scaling.WaveJump[2] * (wave / self.Scaling.WaveJump[3]))
    local scalingFactor = self.Scaling.WaveScaling[1]
        + (self.Scaling.WaveScaling[2] * math.pow(wave, self.Scaling.WaveScaling[3]))
    return jumpModifier * scalingFactor
end

-- Extend GameClass.GetHealthScaling to add game modifier scaling
function Tournament.GetHealthScaling(self: Class, wave: number?)
    local baseScaling = GameClass.GetHealthScaling(self, wave) or 1
    local modifierScaling = self:GetModifierScaling()
    return baseScaling * modifierScaling
end

-- Override GetEnemySpawnPath
function Tournament.GetEnemySpawnPath(self: Class, batch: {})
    local parameters = self:GetParameters()
    local spawnPartName = self.MapClass:GetSpawnPartName()
    local pathIndex = tonumber(string.match(spawnPartName, "%d+")) or 1
    pathIndex = math.clamp(pathIndex, 1, TableUtils.Count(self.MapClass:GetPaths()))
    return batch.Path or pathIndex
end

-- Override UpdateMapData
function Tournament.UpdateMapData(self: Class)
    local parameters = self:GetParameters()

    local _, gamemode = Information.Maps:GetMapDataFallback(parameters.MapName, "Infinite")
    local gamemodeClass = script.Parent.Parent:FindFirstChild(gamemode) and require(script.Parent.Parent[gamemode])
        or InfiniteGamemode

    if gamemodeClass.UpdateMapData then
        gamemodeClass.UpdateMapData(self)
    end

    self.MapData = Information.Maps:GetMapData("Infinite", parameters.MapName)
    local fallbackActData = Information.Maps:GetActData(self.MapData.MapType, parameters.MapName, "Infinite")
        or Information.Maps:GetActData(self.MapData.MapType, parameters.MapName, parameters.ActName)

    self.Waves = self.MapData.Waves or fallbackActData.Waves
    self:SetMaxWave(nil)
end

-- Replaces MapName to "Infinite" for rewards.
function Tournament.SaveCompletionForPlayer(self: Class, player: Player, isVictory: boolean)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local parameters = self:GetParameters()
    local completionMap = TableUtils.Merge(parameters, {
        MapName = "Infinite"
    })
    local wave = self:GetWave()
    playerClass:SaveMapCompletion(completionMap, { Time = self:GetTime(), Wave = wave })
end

function Tournament.GetStageRewards(self: Class, player: Player): { Types.RewardEntry }
    local params = self:GetParameters()
    local parameters = TableUtils.Merge(params, {
        MapName = "Infinite"
    })
    local gamemode, mapName, actName, difficulty = parameters.Gamemode, parameters.MapName, "Any", "Any"

    local gamePlayerClass = self:GetGamePlayer(player)
    local hasCompletedCurrentMap = gamePlayerClass
        and gamePlayerClass.PlayerClass:HasMapCompleted(gamemode, mapName, actName, difficulty)

    return Information.StageDrops:GetDrops(parameters, {
        HasCompletedMap = hasCompletedCurrentMap
    })
end

function Tournament.GetWaveRewards(self: Class, player: Player, wave: number?)
    local wave = wave or self:GetWave()
    local params = self:GetParameters()
    local parameters = TableUtils.Merge(params, {
        MapName = "Infinite"
    })
    local gamemode, mapName, actName, difficulty = parameters.Gamemode, parameters.MapName, "Any", "Any"

    local gamePlayerClass = self:GetGamePlayer(player)
    local hasCompletedCurrentMap = gamePlayerClass
        and gamePlayerClass.PlayerClass:HasMapCompleted(gamemode, mapName, actName, difficulty)

    return Information.StageDrops:GetWaveDrops(wave, parameters, {
        HasCompletedMap = hasCompletedCurrentMap
    })
end

function Tournament.GetEndScreenParameters(self: Class)
    local parameters = self:GetParameters()
    local gamemode, mapName, actName, difficulty =
        parameters.Gamemode, parameters.MapName, parameters.ActName, parameters.Difficult
    return {
        MapName = mapName,
        ActName = actName,
        Difficulty = difficulty,
        Gamemode = gamemode,
        TournamentId = parameters.TournamentId
    }
end

function Tournament.HasNextStage(self: Class)
    return false
end

function Tournament.VerifyAllPlayersCanPlay(self: Class)
    return true
end

function Tournament.Next(self: Class) end
function Tournament.SetNextParameters(self: Class) end

function Tournament._CreateGamePlayer(self: Class, player: Player): BasePlayer.Class
    local parameters: BasePlayer.Parameters = {
        StartingYen = self.Settings.StartingYen,
        UnitManagement = not self:IsActive(),
        GameID = self.GameID,
        MapID = self.MapClass:GetMapID(),
        TimeManager = self.TimeManager,
        GameClass = self
    }
    return BasePlayer.new(player, parameters)
end

return Tournament
