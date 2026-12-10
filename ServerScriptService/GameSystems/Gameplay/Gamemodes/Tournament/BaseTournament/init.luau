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

local BasePlayer = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Tournament.BaseTournament.BasePlayer)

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

    local newParams = TableUtils.Reconcile(tournamentInfo, params)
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
        local playerClass = PlayerClasses[gamePlayer.Player]

        if playerClass then
            tournament:EnsurePlayerBracket(gamePlayer.Player, playerClass)
        end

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
        local totalScore = 0
        local players = self:GetPlayers()
        for _, player in players do
            local gamePlayerClass = self:GetGamePlayer(player)
            if not gamePlayerClass or not gamePlayerClass.Replica.Data[tournamentInfo.ScoreType] then
                continue
            end

            local score = gamePlayerClass.Replica.Data[tournamentInfo.ScoreType] or 0
            totalScore += score
        end

        local host = self:GetAnyHost() or players[1]
        local bracketData = host and tournament.Parameters:GetPlayerTournamentData(host, startSeason)

        if host and tournament.Parameters.PlayerCount == 1 and (not bracketData or not bracketData.TeamKey) then
            local ok, err = tournament:FinalizeTeam(host, true)
            if not ok then
                warn(`BaseTournament GameEnded: FinalizeTeam fallback failed for {host.Name}: {err}`)
            end
            bracketData = tournament.Parameters:GetPlayerTournamentData(host, startSeason)
        end

        local teamKey = bracketData and bracketData.TeamKey
        local bracketName = bracketData and bracketData.BracketName
        local dataKey = bracketData and bracketData.DataKey

        if bracketName and teamKey then
            warn(`Saving score for {bracketName} | {teamKey} | {totalScore} | {startSeason}`)
            tournament:SaveTeamScore(bracketName, teamKey, totalScore, nil, startSeason)
        else
            warn(`Failed save for {bracketName} | {teamKey} | {totalScore} | {startSeason}`)
        end
    end)

    self:UpdateMapData()
    self:SetEndTime(GAME_DURATION, true)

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

-- Override GameClass.GetWaveScaling to change scaling formula
function Tournament.GetWaveScaling(self: Class, wave: number?): number
    local wave = wave or self:GetWave()
    local jumpModifier = self.Scaling.WaveJump[1] + (self.Scaling.WaveJump[2] * (wave / self.Scaling.WaveJump[3]))
    local scalingFactor = self.Scaling.WaveScaling[1]
        + (self.Scaling.WaveScaling[2] * math.pow(wave, self.Scaling.WaveScaling[3]))
    return jumpModifier * scalingFactor
end

-- Override GameClass.UpdateScaling
function Tournament.UpdateScaling(self: Class)
    local parameters = table.clone(self:GetParameters())
    local tournamentId = self.TournamentClass:GetIdentifier()
    parameters.Type = tournamentId

    local scalingInfo: Types.MapScaling = Information.Maps:GetMapScaling(parameters)
    self.Scaling = scalingInfo
end

-- Override GameClass.GetQuestStats to add Tournament ID
function Tournament.GetQuestStats(self: Class)
    local questStats = GameClass.GetQuestStats(self)
    local tournamentId = self.TournamentClass:GetIdentifier()
    questStats.Type = tournamentId
    questStats.TournamentId = tournamentId
    return questStats
end

-- Replaces MapName to TournamentId for rewards.
function Tournament.SaveCompletionForPlayer(self: Class, player: Player, isVictory: boolean)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local parameters = self:GetParameters()
    local completionMap = TableUtils.Merge(parameters, {
        MapName = parameters.TournamentId
    })
    local wave = self:GetWave()
    playerClass:SaveMapCompletion(completionMap, { Time = self:GetTime(), Wave = wave })
end
function Tournament.GetStageRewards(self: Class, player: Player): { Types.RewardEntry }
    local params = self:GetParameters()
    local parameters = TableUtils.Merge(params, {
        MapName = params.TournamentId
    })
    local gamemode, mapName, actName, difficulty = parameters.Gamemode, parameters.MapName, "Any", "Any"

    local gamePlayerClass = self:GetGamePlayer(player)
    local hasCompletedCurrentMap = gamePlayerClass
        and gamePlayerClass.PlayerClass:HasMapCompleted(gamemode, mapName, actName, difficulty)

    return Information.StageDrops:GetDrops(parameters, {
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
