local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ServerModules = ServerStorage.Modules

local PlayerClasses = require(ServerModules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

local TournamentParams = require(script.Parameters)

local TowerOfGod = {}
TowerOfGod.__index = TowerOfGod

type TowerOfGod = typeof(setmetatable({} :: {}, TowerOfGod))
export type Class = TowerOfGod & TournamentClass.Class

local FLOOR_HEADROOM = 9_000
local DAMAGE_HEADROOM = 1_000_000_000_000

function TowerOfGod.new(): Class
    local self = setmetatable(TournamentClass.new(script.Name, TournamentParams) :: any, TowerOfGod) :: Class
    setmetatable(TowerOfGod, TournamentClass)

    self:Initialize()

    return self
end

function TowerOfGod.GetTournamentInfo(self: Class)
    local base = TournamentClass.GetTournamentInfo(self)
    return TableUtils.Merge(base, {
        Milestones = self.Parameters.Milestones,
        IsTraitless = false
    })
end

-- Verify players can play this tournament, check their highest floors
function TowerOfGod.VerifyAccess(self: Class, players: { Player }, queueData: {})
    local floor = queueData.Floor or 1

    for _, player in players do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end

        local tournamentData = self.Parameters:GetPlayerTournamentData(player)
        if not tournamentData or not tournamentData.HighestScore then
            continue
        end

        local highestFloor = tournamentData.HighestScore
        if highestFloor < floor then
            return false, `You have not reached this floor!`
        end
    end

    return true
end

function TowerOfGod.ClaimMilestones(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if not playerClass:Debounce("ClaimMilestones", 1) then
        playerClass:SendWarning(`Please wait and try again!`)
        return
    end

    local id = self:GetIdentifier()
    local season = self.Parameters:GetCurrentSeason()
    local tournamentData = self.Parameters:GetPlayerTournamentData(player)
    if not tournamentData or not tournamentData.HighestScore then
        return
    end

    local highestFloor = tournamentData.HighestScore
    local claimedMilestones = tournamentData.ClaimedMilestones or {}

    for _, milestone in self.Parameters.Milestones do
        local floor = milestone.Floor
        if claimedMilestones[tostring(floor)] then
            continue
        end
        if highestFloor < floor then
            continue
        end

        playerClass:ReconcileSet({
            "TournamentData",
            "ActiveBrackets",
            id,
            tostring(season),
            "ClaimedMilestones",
            tostring(floor)
        }, true)
        playerClass:TryRewardEntries(milestone.Rewards, nil, nil, nil, {
            SourceType = "TowerOfGod",
            SourceSku = "Milestone"
        })
    end
end

-- Overwrite TournamentClass.GetPlayerInfo
function TowerOfGod.GetPlayerInfo(self: Class, player: Player, ...): {}?
    local info = TournamentClass.GetPlayerInfo(self, player, ...)
    if not info then
        return nil
    end

    local floor, damageDealt = self:DecodeScore(info.HighestScore or 0)
    info.HighestScore = floor

    return info
end

-- Overwrite TournamentClass.GetLeaderboard
function TowerOfGod.GetLeaderboard(self: Class, season: number, bracket: string)
    local lb = self.Leaderboard:LeaderboardGetCached(season, bracket)
    if not lb then
        return nil
    end

    local decoded = {}
    for rank, data in lb do
        local floor, damageDealt = self:DecodeScore(data.value)
        decoded[rank] = {
            key = data.key,
            value = floor --data.value,
        }
    end
    return decoded
end

-- Overwrite TournamentClass.GetPlayerPlacement
function TowerOfGod.GetPlayerPlacement(self: Class, player: Player, season: number?): number | "Unranked"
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

function TowerOfGod.SubmitGameScore(
    self: Class,
    players: { Player },
    floor: number,
    season: number?,
    gameStats: {}
): boolean
    local id = self:GetIdentifier()
    local season = season or self.Parameters:GetCurrentSeason()
    local bracketName = "1" -- Since 1 bracket, no need to use datastore call to get brackets
    local dataKey = self.Parameters:GetDataKey(season)

    local achievedAt = os.time()
    local damageDealt = gameStats and gameStats.TotalDamage or 0
    local encodedScore = self:EncodeScore(floor, damageDealt)

    if #players > self.Parameters.PlayerCount then
        return false
    end

    for _, player in players do
        local playerKey = tostring(player.UserId)
        local existing, wasSuccessful = self.Datastore:GetTeamData(bracketName, playerKey, season, dataKey)
        if not wasSuccessful then
            warn(`{id} Datastore failed for {playerKey}`)
            continue
        end

        if not existing then
            self.Datastore:SetTeamData(bracketName, playerKey, {
                HighestScore = 0,
                BracketName = bracketName,
                Key = playerKey
            }, season, dataKey)
            self.Brackets:IncrementCounter(bracketName, season, dataKey)
        end

        local saved = self.Datastore:SaveTeamScore(
            bracketName,
            playerKey,
            encodedScore,
            existing and existing.HighestScore or 0,
            season,
            dataKey
        )
        if not saved then
            warn(saved)
            continue
        end

        local playerClass = PlayerClasses[player]
        if not playerClass then
            continue
        end

        local currentData = self.Parameters:GetPlayerTournamentData(player, season)
        local storedIsStale = currentData and currentData.DataKey and currentData.DataKey ~= dataKey
        local currentHighest = (currentData and currentData.DataKey == dataKey) and currentData.HighestScore or 0
        local currentScore = (currentData and currentData.DataKey == dataKey) and currentData.Score or 0

        local seasonPath = { "TournamentData", "ActiveBrackets", id, tostring(season) }
        if floor > currentHighest or encodedScore > currentScore then
            local equippedUnits = playerClass:GetHotbarUnitsString()
            playerClass:ReconcileSet(
                seasonPath,
                TableUtils.Merge(currentData, {
                    BracketName = bracketName,
                    TeamKey = playerKey,
                    HighestScore = floor,
                    AchievedAt = achievedAt,
                    DamageDealt = damageDealt,
                    Score = encodedScore,
                    DataKey = dataKey,
                    Units = equippedUnits
                })
            )

            --[[

            this WIPES milestones during the set, it only reonciles to the parent, THEN
            creates a new table to place these values in wiping the old table

            playerClass:ReconcileSet({ "TournamentData", "ActiveBrackets", id,
            tostring(season) }, { BracketName = bracketName, TeamKey = playerKey,
            HighestScore = floor, AchievedAt = achievedAt, DamageDealt = damageDealt,
            Score = encodedScore, })
            ]]
        end
    end

    return true
end

-- Override GetResetScore
function TowerOfGod.GetResetScore(self: Class, bracketData: {})
    local highScore = bracketData and bracketData.HighestScore or 0
    if highScore >= 200 then
        return 200
    end
    return highScore
end

-- Override GetResetScoreEncoded
function TowerOfGod.GetResetScoreEncoded(self: Class, bracketData: {}, resetHighScore: number): number
    local damageDealt = bracketData and bracketData.DamageDealt or 0
    return self:EncodeScore(resetHighScore, damageDealt)
end

-- Floor Reached -> Tiebreak Dmg Dealt Clamped so it doesnt bleed through the score - so
-- we can correctly have tiebreaker behavior.
function TowerOfGod.EncodeScore(self: Class, floor: number, damage: number): number
    local clampedFloor = math.clamp(floor, 0, FLOOR_HEADROOM - 1)
    local clampedDamage = math.clamp(damage, 0, DAMAGE_HEADROOM - 1)
    return clampedFloor * DAMAGE_HEADROOM + clampedDamage
end

function TowerOfGod.DecodeScore(self: Class, encodedScore: number): (number, number)
    local floor = math.floor(encodedScore / DAMAGE_HEADROOM)
    local damage = encodedScore % DAMAGE_HEADROOM
    return floor, damage
end

function TowerOfGod.GetDecodedPlayerScore(self: Class, player: Player): (number, number)
    local bracketData = self.Parameters:GetPlayerTournamentData(player)
    if not bracketData or not bracketData.Score then
        return nil
    end
    return self:DecodeScore(bracketData.Score)
end

function TowerOfGod.GetScoreType(self: Class)
    return self.Parameters.ScoreTypes[1]
end

function TowerOfGod.TrackSeasonChange(self: Class) end

-- Overwrite TournamentClass.ConfirmPartyIsTeam
function TowerOfGod.ConfirmPartyIsTeam(self: Class, playerList: { Player }): boolean
    return true
end

return TowerOfGod
