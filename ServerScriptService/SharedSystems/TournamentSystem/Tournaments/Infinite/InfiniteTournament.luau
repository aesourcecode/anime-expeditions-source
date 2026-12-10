local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

local Infinite = {}
Infinite.__index = Infinite

type Infinite = typeof(setmetatable({} :: {}, Infinite))
export type Class = Infinite & TournamentClass.Class

function Infinite.new(TournamentParams, identifier): Class
    local self = setmetatable(TournamentClass.new(identifier, TournamentParams) :: any, Infinite) :: Class
    setmetatable(Infinite, TournamentClass)

    self:Initialize()

    return self
end

function Infinite.GetTournamentInfo(self: Class)
    local base = TournamentClass.GetTournamentInfo(self)
    return TableUtils.Merge(base, {
        SeasonMaps = self.Parameters.SeasonMaps
    })
end

function Infinite.GetMap(self: Class, season: number?)
    local currentSeason = self.Parameters:GetCurrentSeason()
    local season = season or currentSeason

    if season < currentSeason and self.Parameters.SeasonMaps then
        local seasonList = self.Parameters.SeasonMaps[season]
        local index = self.Parameters.MapIndex
        if seasonList and index and seasonList[index] then
            return seasonList[index].MapName
        end
    end

    return self.Parameters.MapName
end

-- Overwrite TournamentClass.ConfirmPartyIsTeam
function Infinite.ConfirmPartyIsTeam(self: Class, playerList: { Player }): boolean
    return true
end

-- Overwrite TournamentClass.GetPlayerInfo
function Infinite.GetPlayerInfo(self: Class, player: Player, ...): {}?
    local info = TournamentClass.GetPlayerInfo(self, player, ...)
    if not info then
        return nil
    end

    local wave, seconds = self:DecodeScore(info.HighestScore or 0)
    info.HighestScore = wave

    return info
end

-- Overwrite TournamentClass.GetLeaderboard
function Infinite.GetLeaderboard(self: Class, season: number, bracket: string)
    local lb = self.Leaderboard:LeaderboardGetCached(season, bracket)
    if not lb then
        return nil
    end

    local decoded = {}
    for rank, data in lb do
        local wave, seconds = self:DecodeScore(data.value)
        decoded[rank] = {
            key = data.key,
            value = wave --data.value,
        }
    end
    return decoded
end

-- Overwrite TournamentClass.GetPlayerPlacement
function Infinite.GetPlayerPlacement(self: Class, player: Player, season: number?): number | "Unranked"
    local seasonNum = season or self.Parameters:GetCurrentSeason()
    local bracketData = self.Parameters:GetPlayerTournamentData(player, seasonNum)
    if not bracketData or not bracketData.BracketName then
        return "Unranked"
    end

    local teamKey = bracketData.TeamKey
    if not teamKey then
        return "Unranked"
    end

    local leaderboard = self.Leaderboard:LeaderboardGetCached(seasonNum, bracketData.BracketName)
    if not leaderboard then
        return "Unranked"
    end

    -- Find this player's score first
    local playerScore
    for _, data in leaderboard do
        if data.key == teamKey then
            playerScore = data.value
            break
        end
    end

    if not playerScore then
        return "Unranked"
    end

    -- Rank = number of players with a strictly HIGHER score + 1
    local rank = 1
    for _, data in leaderboard do
        if data.value > playerScore then
            rank += 1
        end
    end

    return rank
end

function Infinite.SubmitGameScore(
    self: Class,
    players: { Player },
    wave: number,
    finalWaveDuration: number,
    season: number?
): boolean
    local id = self:GetIdentifier()
    local season = season or self.Parameters:GetCurrentSeason()
    local encodedScore = self:EncodeScore(wave, finalWaveDuration)
    local bracketName = "1" -- Since 1 bracket, no need to use datastore call to get brackets
    local teamKey = self:GenerateTeamKeyPlayers(players)
    local dataKey, resetSeason = self.Parameters:GetDataKey(season)

    local existing, wasSuccessful = self.Datastore:GetTeamData(bracketName, teamKey, season, dataKey)
    if not wasSuccessful then
        return false
    end

    if not existing then
        self.Datastore:SetTeamData(bracketName, teamKey, {
            HighestScore = 0,
            BracketName = bracketName,
            Key = teamKey
        }, season, dataKey)
        self.Brackets:IncrementCounter(bracketName, season, dataKey)
    end

    local saved = self.Datastore:SaveTeamScore(
        bracketName,
        teamKey,
        encodedScore,
        existing and existing.HighestScore or 0,
        season,
        dataKey
    )
    if not saved then
        return false
    end

    for _, player in players do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end

        local currentData = self.Parameters:GetPlayerTournamentData(player, season)
        local currentHighest = (currentData and currentData.DataKey == dataKey) and currentData.HighestScore or 0
        local currentScore = (currentData and currentData.DataKey == dataKey) and currentData.Score or 0

        if wave > currentHighest or encodedScore > currentScore then
            local equippedUnits = playerClass:GetHotbarUnitsString()
            playerClass:ReconcileSet(
                { "TournamentData", "ActiveBrackets", id, tostring(season) },
                TableUtils.Merge(currentData or {}, {
                    BracketName = bracketName,
                    TeamKey = teamKey,
                    HighestScore = wave,
                    LastWaveDuration = finalWaveDuration,
                    Score = encodedScore,
                    DataKey = dataKey,
                    Units = equippedUnits
                })
            )
        end
    end

    return true
end

-- Score is wave + seconds alive in final wave Higher wave wins; tiebreak is MORE time
-- alive in final wave 1_000_000 for separation
function Infinite.EncodeScore(self: Class, wave: number, finalWaveDuration: number): number
    return wave * 1_000_000 + math.floor(finalWaveDuration * 100)
end

function Infinite.DecodeScore(self: Class, encodedScore: number): (number, number)
    local wave = math.floor(encodedScore / 1_000_000)
    local seconds = (encodedScore % 1_000_000) / 100
    return wave, seconds
end

function Infinite.GetDecodedPlayerScore(self: Class, player: Player): (number, number)
    local bracketData = self.Parameters:GetPlayerTournamentData(player)
    if not bracketData or not bracketData.Score then
        return nil
    end
    return self:DecodeScore(bracketData.Score)
end

function Infinite.GetScoreType(self: Class)
    return self.Parameters.ScoreTypes[1]
end

function Infinite.TrackSeasonChange(self: Class) end

return Infinite
