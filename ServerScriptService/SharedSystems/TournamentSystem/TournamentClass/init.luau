local PlayerService = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage.Shared
local ServerModules = ServerStorage.Modules

const ConfigProvider = require("@game/ServerStorage/Modules/ConfigProvider")
local CrossServerCommunicator = require(ServerModules.CrossServerCommunicator)
local Information = require(Shared.Information)
local MaidModule = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerModules.PlayerClasses)
local SignalModule = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(Shared.Types)
local Utils = require(Shared.Utils)

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local ReplicaToken = ReplicaService.Token("TournamentData")

local BaseBrackets = require(script.BaseBrackets)
local BaseDatastore = require(script.BaseDatastore)
local BaseLeaderboard = require(script.BaseLeaderboard)

--[[
    Each tournament runs in seasons. Players finalize teams, submit scores, and claim
    rewards after each season ends. Season data is migrated from ActiveBrackets to
    History automatically on season change or player join.

    TO RESET A TOURNAMENT(S):
    Configs:
    `TournamentKey`: { Key: string }
    Reset's all tournament datastores. Make sure Key is a unique string

    `TournamentKey_{tournamentId}_{season}`: { Key: string, ResetSeason: number }
    Reset's specific tournamentId Tournament. Make sure Key is a unique string.
    Make sure ResetSeason is the current season number the tournament is at.
]]

local ActiveTournaments = {}
local Tournament = {}
Tournament.__index = Tournament

local SEASON_CLAIM_WINDOW = 60 * 20
local SEASON_CHECK_INTERVAL = 1
local TOURNAMENT_INVITE_DURATION = 60

export type TeamData = {
    HighestScore: number,
    BracketName: string,
    Key: string
}
export type TournamentParams = {
    ScoreTypes: { [number]: string },
    PlayerCount: number
}

export type Class = typeof(setmetatable(
    {} :: {
        Config: ConfigProvider.Snapshot,
        Replica: ReplicaService.Replica,
        Maid: MaidModule.Class,
        Replicated: boolean,

        Identifier: string,
        Parameters: TournamentParams,

        Datastore: BaseDatastore.Class,
        Brackets: BaseBrackets.Class,
        Leaderboard: BaseLeaderboard.Class,

        Communicator: CrossServerCommunicator.Class,
        SubscribedPlayers: { Leaderboard: {}, Season: {} },

        _replicateSeasonChange: boolean,
        _replicateLeaderboardUpdate: boolean,

        _leaderboardUpdate: SignalModule.Signal<>,
        _seasonChanged: SignalModule.Signal<>
    },
    Tournament
))

function Tournament.new(identifier: string, params: TournamentParams): Class
    if ActiveTournaments[identifier] then
        warn(`Tournament: {identifier} already initialized!`)
        -- Return the live instance: subclass constructors immediately call setmetatable
        -- on this result, which would error on nil
        return ActiveTournaments[identifier]
    end

    local self = setmetatable({
        Config = ConfigProvider.getConfigAsync(),
        Replicated = false,
        Replica = ReplicaService.New({
            Token = ReplicaToken,
            Data = {}
        }),

        -- Params
        Identifier = identifier,
        Parameters = params,

        PendingTeamInvites = {},
        TeamCreation = {},

        -- Subscribtions
        SubscribedPlayers = {
            Leaderboard = {},
            Season = {}
        },

        -- Communicator
        Communicator = CrossServerCommunicator.new(),

        -- Maid
        Maid = MaidModule.new(),

        -- internal variables
        _replicateSeasonChange = true,
        _replicateLeaderboardUpdate = true,

        -- internal signals
        _seasonChanged = SignalModule.new(),
        _leaderboardUpdate = SignalModule.new()
    }, Tournament)

    self:InitializeHelpers(params)

    ActiveTournaments[identifier] = self
    return ActiveTournaments[identifier]
end

function Tournament.GetIdentifier(self: Class): string
    return self.Identifier
end

function Tournament.Initialize(self: Class): ()
    local currentSeason = self.Parameters:GetCurrentSeason()
    if self.Parameters.MaxSeasons and currentSeason > self.Parameters.MaxSeasons then
        self:Destroy()
        return
    end

    self.Brackets:Reset()
    self.Datastore:Reset()
    self.Leaderboard:Reset()

    local tournamentInfo = self:GetTournamentInfo()
    Information.Tournaments[tournamentInfo.Identifier] = tournamentInfo.Info
    Nodes.TOURNAMENT_INITIALIZED:FireSelf(tournamentInfo.Identifier)
    self.Replica:SetValues({}, tournamentInfo)

    self:TrackSeasonChange()

    -- Tournament Key Changes
    self.Maid:Add(self.Config:GetValueChangedSignal("TournamentKey"):Connect(function()
        warn(`GLOBAL CONFIG TOURNAMENT KEY HAS CHANGED!`)
        self.Parameters:ClearDataKeyCache()
        self.Datastore:Reset()
        self.Leaderboard:Reset()
        self.Brackets:Reset()
    end))

    self.Maid:Add(self.Config
        :GetValueChangedSignal(`TournamentKey_{self:GetIdentifier()}_{self.Parameters:GetCurrentSeason()}`)
        :Connect(function()
            warn(`SPECIFIC CONFIG TOURNAMENT KEY: {self:GetIdentifier()} - HAS CHANGED!`)
            self.Parameters:ClearDataKeyCache()
            self.Datastore:Reset()
            self.Leaderboard:Reset()
            self.Brackets:Reset()
        end))

    self.Replica.OnServerEvent:Connect(function(player: Player, requestName: string, ...)
        assert(typeof(requestName) == "string", `invalid requestName {requestName}`)

        local index = `Request_{requestName}`
        warn(index, self[index])
        if not self[index] then
            warn(`Unknown request {requestName}`)
            return
        end
        self[index](self, player, ...)
    end)

    -- Player connections self.Maid:Add(Nodes.PLAYER_CLASS_LOADED:Connect(function(player,
    -- playerClass: PlayerClasses.Class) self:OnPlayerAdded(player, playerClass) end))

    self.Maid:Add(PlayerService.PlayerRemoving:Connect(function(player)
        self:OnPlayerRemoved(player)
    end))

    self:Replicate()
end

function Tournament.InitializeHelpers(self: Class, params)
    self.Brackets = BaseBrackets.new(params)
    self.Datastore = BaseDatastore.new(params)
    self.Leaderboard = BaseLeaderboard.new(params, self.Datastore, self.Brackets, self.Communicator)
end

function Tournament.Replicate(self: Class)
    if self.Replicated then
        return
    end
    self.Replica:Replicate()
    self.Replicated = true
end

function Tournament.TrackSeasonChange(self: Class)
    local seasonUpdateLoop = task.spawn(function()
        while true do
            task.wait(SEASON_CHECK_INTERVAL)
            local newSeason = self.Parameters:GetCurrentSeason()
            if newSeason ~= self.Replica.Data.Season then
                for _, player in PlayerService:GetPlayers() do
                    self:MigratePlayerSeasons(player)
                end

                self.TeamCreation = {}
                self.Maid:DoCleaning()

                task.defer(function()
                    self:Initialize()
                    self._seasonChanged:Fire()
                    self._leaderboardUpdate:Fire()
                end)

                break
            end
        end
    end)
    self.Maid:Add(seasonUpdateLoop)
end

function Tournament.RestoreFromHistory(self: Class, player: Player, playerClass: PlayerClasses.Class): ()
    local id = self:GetIdentifier()
    local season = self.Parameters:GetCurrentSeason()
    local seasonStr = tostring(season)

    if self.Parameters.IsSeasonEnded and self.Parameters:IsSeasonEnded() then
        return
    end

    local tournamentData = playerClass.Replica.Data.TournamentData
    local historyEntry = tournamentData.History and tournamentData.History[id] and tournamentData.History[id][seasonStr]
    if not historyEntry then
        return
    end

    playerClass:ReconcileSet({ "TournamentData", "ActiveBrackets", id, seasonStr }, historyEntry)
    playerClass:ReconcileSet({ "TournamentData", "History", id, seasonStr }, nil)
end

function Tournament.OnPlayerAdded(self: Class, player: Player, playerClass: PlayerClasses.Class): ()
    if playerClass and playerClass:IsInAFKChamber() then
        return
    end
    if playerClass and not playerClass:HasGameAccess() then
        return
    end

    self:MigratePlayerSeasons(player, playerClass)

    if not (self.Parameters.IsSeasonEnded and self.Parameters:IsSeasonEnded()) then
        self:GetPlayerTeamKey(player)
    end
    -- self:GetPlayerTeamKey(player)

    if self:GetIdentifier() == "Release" then
        self:RestoreFromHistory(player, playerClass)
    end

    self:EnsurePlayerBracket(player, playerClass)
    self:RepairPlayerRewardData(player, playerClass)
end

function Tournament.OnPlayerRemoved(self: Class, player: Player): ()
    -- Session-team cleanup only: no datastore reads on disconnect. LeaveTeam's
    -- GetPlayerTeamKey guard costs a GetAsync per tournament per disconnect, and
    -- finalized players are never in TeamCreation anyway - so it's pure waste, and during
    -- a migration wave it's a huge one.
    local userId = player.UserId
    for leaderUserId, teamData in self.TeamCreation do
        if teamData.Team then
            local index = table.find(teamData.Team, userId)
            if index then
                table.remove(teamData.Team, index)
                if #teamData.Team > 0 then
                    self:SyncSessionTeam(leaderUserId)
                end
                break
            end
        end
    end
    self.TeamCreation[userId] = nil
end

-- Changes every 2 season
function Tournament.GetScoreType(self: Class)
    local currentSeason = self.Parameters:GetCurrentSeason()

    local cycleIndex = math.floor((currentSeason - 1) / 2)
    local index = (cycleIndex % #self.Parameters.ScoreTypes) + 1
    return self.Parameters.ScoreTypes[index]
end

function Tournament.GetQueueMaxPlayers(self: Class)
    return self.Parameters.PlayerCount
end

function Tournament.GetTournamentInfo(self: Class)
    local serializedParams = TableUtils.CopySerializable(self.Parameters)
    local currentSeason = self.Parameters:GetCurrentSeason()
    return {
        DisplayName = self.Parameters:GetDisplayName(),
        DataKey = self.Parameters:GetDataKey(currentSeason),
        Identifier = self:GetIdentifier(),
        Info = serializedParams,
        ScoreType = self:GetScoreType(),
        Season = currentSeason,
        SeasonEndDisplay = self.Parameters.SeasonEndDisplay,
        Seed = self:GetTournamentSeed(currentSeason),
        PrevSeed = self:GetTournamentSeed(currentSeason - 1),
        EndsAt = self.Parameters:GetSeasonEndTime(currentSeason),
        PlayerCount = self.Parameters.PlayerCount,
        MaxBrackets = self.Parameters.MaxBrackets,
        RequiresTeam = self.Parameters.RequiresTeam,

        Modifiers = self.Parameters.Modifiers,
        Resistances = self.Parameters.Resistances,

        MapName = self.Parameters.MapName,
        Difficulty = "Hard",
        ActName = self.Parameters.ActName or "Competitive",
        NextAllowed = self.Parameters.NextAllowed,

        IsGlobalTournament = self.Parameters.IsGlobalTournament,
        LayoutOrder = self.Parameters.LayoutOrder or 1,
        Rewards = self.Parameters.Rewards,
        CombineSameScoreRanks = self.Parameters.CombineSameScoreRanks
    }
end

function Tournament.GetLeaderboard(self: Class, season: number, bracket: string)
    local dataKey = self.Parameters:GetDataKey(season)
    return self.Leaderboard:LeaderboardGetCached(season, bracket, false, dataKey)
end

function Tournament.GetTournamentSeed(self: Class, season: number?): number
    local season = season or self.Parameters:GetCurrentSeason()
    local randomSeed = self.Parameters.SeedOffset or 1
    return (self.Parameters.StartTime or 0) + season * randomSeed
end

function Tournament.GetMap(self: Class, season: number)
    local currentSeason = season or self.Parameters:GetCurrentSeason()
    local allMaps = Information.Maps:GetOrderedMaps("Infinite")
    local mapCount = #allMaps

    local function getIndex(s, cache)
        if cache[s] then
            return cache[s]
        end

        local seed = self:GetTournamentSeed(s)
        local offset = (s * 37) % mapCount
        local index = ((seed + offset) % mapCount) + 1

        if s > 1 then
            local prevIndex = getIndex(s - 1, cache)
            if index == prevIndex then
                index = (index % mapCount) + 1
            end
        end

        cache[s] = index
        return index
    end

    return allMaps[getIndex(currentSeason, {})]
end

-- Teams

-- Confirm party is a team in the tournament
function Tournament.ConfirmPartyIsTeam(self: Class, playerList: { Player }): boolean
    local id = self:GetIdentifier()
    local playerCount = self.Parameters.PlayerCount
    local requiresTeam = self.Parameters.RequiresTeam

    if #playerList <= 0 then
        return false
    end

    if playerCount <= 1 or not requiresTeam then
        self:FinalizeTeam(playerList[1], true)
        return true
    end

    if #playerList < playerCount then
        return false
    end

    local teamKey
    for _, player in playerList do
        local playerTeamKey = self:GetPlayerTeamKey(player)
        if not playerTeamKey then
            return false
        end

        if not teamKey then
            teamKey = playerTeamKey
            continue
        end

        if teamKey ~= playerTeamKey then
            return false
        end
    end

    return true
end

-- Generate team key for finalized team
function Tournament.GenerateTeamKey(self: Class, teamUserIds: { number }): string
    return table.concat(teamUserIds, ",")
end

function Tournament.GenerateTeamKeyPlayers(self: Class, players: { Player }): string
    local userIds = {}
    for _, player in players do
        table.insert(userIds, player.UserId)
    end
    table.sort(userIds)
    return self:GenerateTeamKey(userIds)
end

-- Format userids from the teamkey
function Tournament.GetTeamUserIds(self: Class, teamKey: string): { number }
    local keys = string.split(teamKey, ",")
    local userIds = {}
    for _, id in keys do
        if not tonumber(id) then
            continue
        end
        table.insert(userIds, tonumber(id))
    end
    return userIds
end

function Tournament.GetResetScore(self: Class, bracketData: {})
    return 0
end

function Tournament.GetResetScoreEncoded(self: Class, bracketData: {}, resetHighScore: number): number
    return resetHighScore
end

-- Get team key from players data & check if team is still active
function Tournament.GetPlayerTeamKey(self: Class, player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local id = self:GetIdentifier()
    local season = self.Parameters:GetCurrentSeason()

    local bracketData = self.Parameters:GetPlayerTournamentData(player)
    local teamKey = bracketData and bracketData.TeamKey
    local bracketName = bracketData and bracketData.BracketName

    if not teamKey or not bracketName then
        return nil
    end

    local dataKey = bracketData and bracketData.DataKey
    local currentDataKey, resetSeason = self.Parameters:GetDataKey(season)
    if dataKey ~= currentDataKey then
        if playerClass and playerClass.ReconcileSet then
            local tournamentData = playerClass.Replica.Data.TournamentData
            local alreadyMigrated = tournamentData.History
                and tournamentData.History[id]
                and tournamentData.History[id][tostring(season)] ~= nil
            local basePath = alreadyMigrated and { "TournamentData", "History", id, tostring(season) }
                or { "TournamentData", "ActiveBrackets", id, tostring(season) }

            local resetHighScore = self:GetResetScore(bracketData)
            local encodedScore = self:GetResetScoreEncoded(bracketData, resetHighScore)

            playerClass:ReconcileSet(TableUtils.Extend(basePath, { "HighestScore" }), resetHighScore)
            playerClass:ReconcileSet(TableUtils.Extend(basePath, { "Score" }), encodedScore)
            playerClass:ReconcileSet(TableUtils.Extend(basePath, { "DataKey" }), currentDataKey)

            self.Datastore:SetTeamData(bracketName, teamKey, {
                HighestScore = encodedScore,
                BracketName = bracketName,
                Key = teamKey
            }, season, currentDataKey)
            self.Brackets:IncrementCounter(bracketName, season, currentDataKey)
        end
        return teamKey
    end

    local teamData, wasSuccessful = self.Datastore:GetTeamData(bracketName, teamKey, season, dataKey)
    if not wasSuccessful then
        return teamKey
    end

    if not teamData then
        -- keys already confirmed to match here, so this really is "genuinely gone"
        self.Brackets:DecrementCounter(bracketName, season, dataKey)
        if playerClass and playerClass.ReconcileSet then
            playerClass:ReconcileSet({ "TournamentData", "ActiveBrackets", id, tostring(season) }, nil)
        end
        return nil
    end

    -- if bracket is ever inconsistent with the team, reset bracketname..
    if teamData.BracketName and teamData.BracketName ~= bracketName then
        playerClass:ReconcileSet(
            { "TournamentData", "ActiveBrackets", id, tostring(season), "BracketName" },
            teamData.BracketName
        )
    end

    return teamKey
end

function Tournament.SyncSessionTeam(self: Class, leaderUserId: number)
    local id = self:GetIdentifier()
    local teamData = self.TeamCreation[leaderUserId]
    local team = teamData and teamData.Team

    -- Nothing to sync if there is no team
    if not team or #team == 0 then
        return
    end

    for _, userId in team do
        local plr = PlayerService:GetPlayerByUserId(userId)
        local playerClass = plr and PlayerClasses[plr]
        if playerClass then
            playerClass:SessionReconcileSet({ "NewTournamentTeam", id }, team)
        end
    end
end

function Tournament.ClearSessionTeam(self: Class, teamUserIds: { number })
    local id = self:GetIdentifier()
    for _, userId in teamUserIds do
        local plr = PlayerService:GetPlayerByUserId(userId)
        local playerClass = plr and PlayerClasses[plr]
        if playerClass then
            playerClass:SessionReconcileSet({ "NewTournamentTeam", id }, nil)
        end
    end
end

-- Invite player to team before finalizing team
function Tournament.InvitePlayerToTeam(self: Class, player: Player, targetUserId: number): (boolean, string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false, `Player data not loaded`
    end

    local playerTeamKey = self:GetPlayerTeamKey(player)
    if playerTeamKey then
        return false, `Already in a finalized team!`
    end

    local id = self:GetIdentifier()

    if not self.TeamCreation[player.UserId] then
        self.TeamCreation[player.UserId] = {
            Team = { player.UserId },
            PendingInvites = {}
        }
    end

    if #self.TeamCreation[player.UserId].Team >= self.Parameters.PlayerCount then
        return false, `Team is already full!`
    end

    local targetPlayer = PlayerService:GetPlayerByUserId(targetUserId)
    local targetPlayerClass = targetPlayer and PlayerClasses[targetPlayer]
    if not targetPlayerClass then
        return false, "That player is not in this server!"
    end

    local pendingInvites = targetPlayerClass:SessionGet({ "TournamentTeamInvites" }) or {}
    local existing = pendingInvites[player.UserId]

    if existing and existing.ExpiresAt > os.time() then
        return false, "This player is already invited!"
    end

    self:ClearPendingInvite(targetPlayer, player.UserId)

    local inviteData = {
        TournamentId = id,
        From = player.UserId,
        ExpiresAt = os.time() + TOURNAMENT_INVITE_DURATION
    }

    targetPlayerClass:SessionReconcileSet({ "TournamentTeamInvites", player.UserId }, inviteData)

    self.TeamCreation[player.UserId].PendingInvites[targetUserId] = true
    task.delay(TOURNAMENT_INVITE_DURATION, function()
        local target = PlayerService:GetPlayerByUserId(targetUserId)
        if target then
            self:ClearPendingInvite(target, player.UserId)
        end

        if self.TeamCreation[player.UserId] then
            self.TeamCreation[player.UserId].PendingInvites[targetUserId] = nil
        end
    end)

    playerClass:SendSuccess(`You invited {targetPlayer.Name} to your tournament team!`)
    targetPlayerClass:SendMessage(`You have been invited to a {id} tournament team by {player.Name}!`)

    return true
end

function Tournament.ClearPendingInvite(self: Class, player: Player, invitePlayerId: number?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if invitePlayerId ~= nil then
        playerClass:SessionReconcileSet({ "TournamentTeamInvites", invitePlayerId }, nil)
    else
        local pendingInvites = playerClass:SessionGet({ "TournamentTeamInvites" }) or {}
        for inviterId, inviteData in pendingInvites do
            if inviteData.TournamentId == self:GetIdentifier() then
                playerClass:SessionReconcileSet({ "TournamentTeamInvites", inviterId }, nil)
            end
        end
    end
end

function Tournament.AcceptPlayerInvite(self: Class, player: Player, invitePlayerId: number): (boolean, string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false, `Player data not loaded`
    end

    local id = self:GetIdentifier()

    local pendingInvites = playerClass:SessionGet({ "TournamentTeamInvites" }) or {}
    local inviteData = pendingInvites[invitePlayerId]

    if not inviteData then
        return false, "No invite"
    end

    if inviteData.ExpiresAt <= os.time() then
        self:ClearPendingInvite(player, invitePlayerId)
        return false, "Invite expired"
    end

    if inviteData.From ~= invitePlayerId then
        return false, "Invite no longer valid"
    end

    local leaderPlayer = PlayerService:GetPlayerByUserId(invitePlayerId)
    if not leaderPlayer or not self.TeamCreation[invitePlayerId] then
        self:ClearPendingInvite(player, invitePlayerId)
        return false, "Invite expired"
    end

    local teamData = self.TeamCreation[invitePlayerId]
    local maxPlayers = self.Parameters.PlayerCount

    if #teamData.Team >= maxPlayers then
        return false, `Team has maximum amount of players!`
    end

    for leaderId, otherTeam in self.TeamCreation do
        if leaderId == player.UserId then
            continue
        end
        if table.find(otherTeam.Team, player.UserId) then
            return false, `Player is already in a team!`
        end
    end

    self:ClearPendingInvite(player, invitePlayerId)
    teamData.PendingInvites[player.UserId] = nil
    table.insert(teamData.Team, player.UserId)

    -- Discard the accepting player's own leader entry
    if self.TeamCreation[player.UserId] then
        self:ClearSessionTeam(self.TeamCreation[player.UserId].Team)
        self.TeamCreation[player.UserId] = nil
    end

    self:SyncSessionTeam(invitePlayerId)

    playerClass:SendSuccess(`You joined {leaderPlayer.Name}'s tournament team!`)
    return true
end

function Tournament.DisbandTeam(self: Class, player: Player): (boolean, string)
    local teamData = self.TeamCreation[player.UserId]
    if not teamData then
        return false
    end

    self:ClearSessionTeam(teamData.Team)
    self.TeamCreation[player.UserId] = nil

    return true
end

-- Kick player from team before finalizing team
function Tournament.KickPlayerFromTeam(self: Class, player: Player, targetUserId: number): (boolean, string)
    local targetPlayer = PlayerService:GetPlayerByUserId(targetUserId)
    if not targetPlayer or player.UserId == targetUserId then
        return false
    end

    local playerTeamKey = self:GetPlayerTeamKey(player)
    if playerTeamKey then
        return false, `Already in a finalized team!`
    end

    if not self.TeamCreation[player.UserId] or self.TeamCreation[player.UserId].Team[1] ~= player.UserId then
        return false, `You're not able to kick players!`
    end

    if not table.find(self.TeamCreation[player.UserId].Team, targetUserId) then
        return false, `This player is not on the team!`
    end

    self:LeaveTeam(targetPlayer)

    return true
end

function Tournament.LeaveTeam(self: Class, player: Player): (boolean, string)
    local playerTeamKey = self:GetPlayerTeamKey(player)
    if playerTeamKey then
        return false, `Already in a finalized team!`
    end

    for leaderUserId, teamData in self.TeamCreation do
        if teamData.Team then
            local index = table.find(teamData.Team, player.UserId)
            if index then
                table.remove(teamData.Team, index)

                -- Clear this player's temp team and update remaining members
                local playerClass = PlayerClasses[player]
                if playerClass then
                    local id = self:GetIdentifier()
                    playerClass:SessionReconcileSet({ "NewTournamentTeam", id }, nil)
                end

                -- Sync updated team to remaining members
                if #teamData.Team > 0 then
                    self:SyncSessionTeam(leaderUserId)
                end
                return true
            end
        end
    end

    return false, `You are not in a team!`
end

-- Set final team into tournament datastore
function Tournament.FinalizeTeam(self: Class, player: Player, forceFinalize: boolean?): (boolean, string)
    self.FinalizingPlayers = self.FinalizingPlayers or {}

    if self.FinalizingPlayers[player.UserId] then
        return false, "Already finalizing your team!"
    end

    self.FinalizingPlayers[player.UserId] = true

    local success, result = self:_FinalizeTeam(player, forceFinalize)

    self.FinalizingPlayers[player.UserId] = nil

    return success, result
end

function Tournament._FinalizeTeam(self: Class, player: Player, forceFinalize: boolean?): (boolean, string)
    local playerTeamKey = self:GetPlayerTeamKey(player)
    if playerTeamKey then
        return false, `Already in a finalized team!`
    end

    if self.Parameters.IsSeasonEnded and self.Parameters:IsSeasonEnded() then
        return false, `This season already ended.`
    end

    local id = self:GetIdentifier()
    local season = self.Parameters:GetCurrentSeason()

    local teamData = self.TeamCreation[player.UserId]

    if forceFinalize then
        teamData = { Team = { player.UserId } }
    end

    if not teamData then
        return false, `No team created!`
    end
    if #teamData.Team ~= self.Parameters.PlayerCount then
        return false, `Team must have the required amount of players!`
    end

    for _, userId in teamData.Team do
        local plr = PlayerService:GetPlayerByUserId(userId)
        if not plr then
            return false, "All team members must be online to finalize!"
        end
        if self:GetPlayerTeamKey(plr) then
            return false, "One of the players is already in a finalized team!"
        end
    end

    local teamKey = self:GenerateTeamKey(teamData.Team)
    local existingData = self.Parameters:GetPlayerTournamentData(player, season)
    local existingBracket = existingData and existingData.BracketName
    local dataKey = self.Parameters:GetDataKey(season)

    -- This solves duo+ infinitely getting random bracket from same bracket pool
    local bracketSeed
    if #teamData.Team > 1 then
        for _, userId in teamData.Team do
            bracketSeed = (bracketSeed or 0) + userId
        end
    end
    local bracketName = existingBracket or self.Brackets:GetRandomBracket(season, dataKey, bracketSeed)

    local existingTeamData, wasSuccessful = self.Datastore:GetTeamData(bracketName, teamKey, season, dataKey)
    if not wasSuccessful then
        return false, "Unable to load your team. Please try again."
    end
    if not existingTeamData then
        local saved = self.Datastore:SetTeamData(bracketName, teamKey, {
            HighestScore = 0,
            BracketName = bracketName,
            Key = teamKey
        }, season, dataKey)
        if not saved then
            return false, "Unable to save your team. Please try again."
        end
    end

    -- self.Datastore:SetTeamData(bracketName, teamKey, { HighestScore = 0, BracketName =
    -- bracketName, Key = teamKey }, season, dataKey)

    if not existingBracket then
        self.Brackets:IncrementCounter(bracketName, season, dataKey)
    end

    for _, userId in teamData.Team do
        local plr = PlayerService:GetPlayerByUserId(userId)
        local playerClass = PlayerClasses[plr]
        if playerClass then
            local previousData = playerClass.Replica.Data.TournamentData.ActiveBrackets[id]
            local previousSeasonData = previousData and previousData[tostring(season)]
            playerClass:ReconcileSet(
                { "TournamentData", "ActiveBrackets", id, tostring(season) },
                TableUtils.Merge(previousSeasonData or {}, {
                    BracketName = bracketName,
                    TeamKey = teamKey,
                    Team = table.clone(teamData.Team),
                    DataKey = dataKey
                })
            )
        end
    end

    self:ClearSessionTeam(teamData.Team)
    self.TeamCreation[player.UserId] = nil

    return true
end

-- Player forfeits their team one time per season
function Tournament.ForfeitTeam(self: Class, player: Player): (boolean, string)
    local playerClass = PlayerClasses[player]
    local playerTeamKey = self:GetPlayerTeamKey(player)
    if not playerTeamKey then
        return false, `No team to forfeit!`
    end

    local id = self:GetIdentifier()
    local season = self.Parameters:GetCurrentSeason()

    local bracketData = self.Parameters:GetPlayerTournamentData(player, season)
    if not bracketData or not bracketData.BracketName then
        return false, `Missing tournament data for this season..`
    end
    if bracketData.Forfeited then
        return false, `You already forfeited once this season!`
    end

    local bracketName = bracketData.BracketName
    local dataKey = bracketData.DataKey

    playerClass:Set({ "TournamentData", "ActiveBrackets", id, tostring(season) }, {
        Forfeited = true
    })

    local teamUserIds = self:GetTeamUserIds(playerTeamKey) or {}
    for _, userId in teamUserIds do
        if userId ~= player.UserId then
            local plr = PlayerService:GetPlayerByUserId(userId)
            local plrClass = plr and PlayerClasses[plr]
            if plr and plrClass then
                plrClass:ReconcileSet({ "TournamentData", "ActiveBrackets", id, tostring(season) }, nil)
            else
                Nodes.SEND_DATA_MESSAGE:FireSelf(tostring(userId), {
                    Type = "SetPlayerData",
                    Paths = {
                        { { "TournamentData", "ActiveBrackets", id, tostring(season) }, nil }
                    }
                })
            end
        end
    end

    self.Datastore:RemoveTeamData(bracketName, playerTeamKey, season, dataKey)
    self.Brackets:DecrementCounter(bracketName, season, dataKey)
    return true
end

function Tournament.WipePlayerDatastoreScores(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local tournamentData = playerClass:Get({ "TournamentData" })
    if not tournamentData then
        return
    end

    for _, source in { tournamentData.ActiveBrackets, tournamentData.History } do
        if not source then
            continue
        end
        for tournamentId, seasons in source do
            local tournament = Tournament.Get(tournamentId)
            if not tournament then
                continue
            end
            for seasonStr, bracketData in seasons do
                local season = tonumber(seasonStr)
                local teamKey = bracketData and bracketData.TeamKey
                local bracketName = bracketData and bracketData.BracketName
                local dataKey = bracketData and bracketData.DataKey
                if not season or not teamKey or not bracketName or not dataKey then
                    continue
                end

                local existing = tournament.Datastore:GetTeamData(bracketName, teamKey, season, dataKey)
                if existing then
                    tournament.Datastore:RemoveTeamData(bracketName, teamKey, season, dataKey)
                    tournament.Brackets:DecrementCounter(bracketName, season, dataKey)
                end
            end
        end
    end
end

-- Player Data

function Tournament.GetPlayerInfo(self: Class, player: Player, ...): {}?
    local bracketData = self.Parameters:GetPlayerTournamentData(player, nil, ...)
    local teamKey = self:GetPlayerTeamKey(player, ...)
    local dataKey = bracketData and bracketData.DataKey

    -- Get team data from datastore
    local teamData = nil
    if teamKey and bracketData and bracketData.BracketName then
        teamData = self.Datastore:GetTeamData(bracketData.BracketName, teamKey, nil, dataKey)
    end

    local teamUserIds = teamKey and self:GetTeamUserIds(teamKey) or { player.UserId }
    local placement = self:GetPlayerPlacement(player, nil, ...)

    return {
        TeamKey = teamKey,
        BracketName = (bracketData and bracketData.BracketName)
            or (teamData and teamData.BracketName)
            or self.Brackets:GetRandomBracket(),
        HighestScore = (teamData and teamData.HighestScore) or 0,
        Team = teamUserIds,
        Finalized = teamData ~= nil,
        Placement = placement
    }
end

-- Return's players rank in a specific season
function Tournament.GetPlayerPlacement(self: Class, player: Player, season: number?): number | "Unranked"
    local seasonNum = season or self.Parameters:GetCurrentSeason()
    local bracketData = self.Parameters:GetPlayerTournamentData(player, seasonNum)
    if not bracketData or not bracketData.BracketName then
        return `Unranked`
    end

    local teamKey = bracketData.TeamKey
    if not teamKey then
        return "Unranked"
    end

    local dataKey = bracketData and bracketData.DataKey
    local leaderboard = self.Leaderboard:LeaderboardGetCached(seasonNum, bracketData.BracketName, false, dataKey)
    if not leaderboard then
        return "Unranked"
    end

    for placement, data in leaderboard do
        if data.key == `{teamKey}` then
            return placement
        end
    end

    return "Unranked"
end

-- Save team score to data
function Tournament.SaveTeamScore(
    self: Class,
    bracketName: string,
    teamKey: string,
    newScore: number,
    saveKey: string?,
    season: number?
): boolean
    local id = self:GetIdentifier()
    local season = season or self.Parameters:GetCurrentSeason()
    local teamUserIds = self:GetTeamUserIds(teamKey) or {}
    local dataKey = self.Parameters:GetDataKey(season)

    local currentHighest = 0
    for _, userId in teamUserIds do
        local plr = PlayerService:GetPlayerByUserId(userId)
        local plrClass = plr and PlayerClasses[plr]
        if not plr or not plrClass then
            warn(`Unable to find player or profile for player with id: {userId}!`)
            continue
        end

        local activeBrackets = plrClass.Replica.Data.TournamentData.ActiveBrackets
        local currentBracket = activeBrackets and activeBrackets[id]
        local currentSeasonData = currentBracket and currentBracket[tostring(season)]

        local storedDataKey = currentSeasonData and currentSeasonData.DataKey
        local highestScore = (currentSeasonData and storedDataKey == dataKey) and currentSeasonData.HighestScore or 0
        if highestScore > currentHighest then
            currentHighest = highestScore
        end
    end

    local saved = self.Datastore:SaveTeamScore(bracketName, teamKey, newScore, currentHighest, season, dataKey)
    if not saved then
        return false
    end

    for _, userId in teamUserIds do
        local plr = PlayerService:GetPlayerByUserId(userId)
        local plrClass = plr and PlayerClasses[plr]
        if plr and plrClass then
            local tournamentData = plrClass.Replica.Data.TournamentData
            local alreadyMigrated = tournamentData.History
                and tournamentData.History[id]
                and tournamentData.History[id][tostring(season)] ~= nil

            local basePath = alreadyMigrated and { "TournamentData", "History", id, tostring(season) }
                or { "TournamentData", "ActiveBrackets", id, tostring(season) }

            local equippedUnits = plrClass:GetHotbarUnitsString()
            plrClass:ReconcileSet(TableUtils.Extend(basePath, { "Units" }), equippedUnits)
            plrClass:ReconcileSet(TableUtils.Extend(basePath, { saveKey or "HighestScore" }), newScore)
            plrClass:ReconcileSet(TableUtils.Extend(basePath, { "DataKey" }), dataKey)
        end
    end

    return true
end

function Tournament.EnsurePlayerBracket(self: Class, player: Player, playerClass: PlayerClasses.Class)
    if not self.Parameters.FinalizeTeamOnJoin then
        return
    end

    local playerClass = playerClass or PlayerClasses[player]
    if not playerClass then
        return
    end

    local id = self:GetIdentifier()
    local season = self.Parameters:GetCurrentSeason()

    local existing = self.Parameters:GetPlayerTournamentData(player, season)
    if existing and existing.TeamKey and existing.BracketName then
        return
    end

    local playerClass = playerClass or PlayerClasses[player]
    if not playerClass then
        return
    end

    if existing and existing.TeamKey and not existing.BracketName then
        -- Just assign a new bracket
        local teamUserIds = self:GetTeamUserIds(existing.TeamKey)
        if #teamUserIds <= 1 then
            local dataKey = self.Parameters:GetDataKey(season)
            local bracketName = self.Brackets:GetRandomBracket(season, dataKey)

            self.Datastore:SetTeamData(bracketName, existing.TeamKey, {
                HighestScore = existing.HighestScore or 0,
                BracketName = bracketName,
                Key = existing.TeamKey
            }, season, dataKey)

            self.Brackets:IncrementCounter(bracketName, season, dataKey)

            playerClass:ReconcileSet(
                { "TournamentData", "ActiveBrackets", id, tostring(season), "BracketName" },
                bracketName
            )
            playerClass:ReconcileSet({ "TournamentData", "ActiveBrackets", id, tostring(season), "DataKey" }, dataKey)
            return
        end
    end

    if self.Parameters.PlayerCount == 1 or not self.Parameters.RequiresTeam then
        self:FinalizeTeam(player, true)
        return
    end

    local dataKey = self.Parameters:GetDataKey(season)
    local bracketName = existing and existing.BracketName or self.Brackets:GetRandomBracket(season, dataKey)

    self.Brackets:IncrementCounter(bracketName, season, dataKey)

    -- local bracketDisplayName =
    -- Information.Tournaments:GetBracketDisplayName(bracketName)
    -- warn(`SETTING {player.Name} BRACKET IN {id} TOURNAMNET TO: {bracketName} / {bracketDisplayName}`)

    playerClass:ReconcileSet({ "TournamentData", "ActiveBrackets", id, tostring(season) }, {
        BracketName = bracketName,
        DataKey = dataKey
    })
end

function Tournament.MigratePlayerSeasons(self: Class, player: Player, playerClass: PlayerClasses.Class): ()
    local playerClass = playerClass or PlayerClasses[player]
    if not playerClass then
        return
    end

    local data = playerClass.Replica.Data :: any
    local tournamentData = data.TournamentData
    if not tournamentData then
        return
    end

    local id = self:GetIdentifier()
    local currentSeason = self.Parameters:GetCurrentSeason()
    local maxSeasons = self.Parameters.MaxSeasons

    local activeByTournament = tournamentData.ActiveBrackets and tournamentData.ActiveBrackets[id]
    if not activeByTournament then
        return
    end

    for seasonStr, bracketData in activeByTournament do
        local seasonNum = tonumber(seasonStr)

        local shouldMigrate
        if maxSeasons and seasonNum >= maxSeasons then
            shouldMigrate = os.time() >= self.Parameters:GetSeasonEndTime(seasonNum)
        else
            shouldMigrate = seasonNum < currentSeason
        end

        if shouldMigrate then
            -- Move this season’s active entry into History
            playerClass:ReconcileSet({
                "TournamentData",
                "History",
                id,
                seasonStr
            }, bracketData)

            -- Remove from ActiveBrackets
            playerClass:ReconcileSet({
                "TournamentData",
                "ActiveBrackets",
                id,
                seasonStr
            }, nil)
        end
    end
end

-- Repair the tournaments older rewards that require Season or Placement if they have the
-- asset, repair its Data entry, filling in correct Placement values, etc
function Tournament.RepairPlayerRewardData(self: Class, player: Player, playerClass: PlayerClasses.Class)
    playerClass = playerClass or PlayerClasses[player]
    if not playerClass then
        return
    end

    local id = self:GetIdentifier()
    local historyById = playerClass:Get({ "TournamentData", "History", id })
    if not historyById then
        return
    end

    local count = 0
    local function isUnresolved(value)
        return value == nil or value == true
    end

    for seasonStr, entry in historyById do
        local seasonNum = tonumber(seasonStr)
        if not seasonNum or not entry.IsClaimed then
            continue
        end

        local rewards = Information.Tournaments:GetSeasonRewards(self.Parameters, seasonNum)
        if not rewards then
            continue
        end

        local placement, percentile, globalRank = entry.Placement, entry.Percentile, entry.GlobalRank
        local pool = Tournament.GetRewardPool(rewards.Rewards, globalRank, placement, percentile, entry.HighestScore)

        for _, reward in pool do
            local template = reward.Data
            if not template or (template.Season == nil and template.Placement == nil) then
                continue
            end
            if Information:IsAssetStackable(reward.Asset) then
                continue
            end

            local expected = TableUtils.Copy(template, true)
            if expected.Map == true then
                expected.Map = self:GetMap(seasonNum)
            end
            expected.BracketName = entry.BracketName
            expected.Placement = placement
            expected.Percentile = percentile
            expected.GlobalRank = globalRank

            local inventoryKey = Information:GetAssetInventoryKey(reward.Asset)

            for assetId, data in playerClass:Get({ inventoryKey }) or {} do
                if type(data) ~= "table" or data.Asset ~= reward.Asset or data.Season ~= seasonNum then
                    continue
                end
                -- Guard against the same asset awarded by a different tournament in the
                -- same season number
                if data.BracketName ~= nil and data.BracketName ~= entry.BracketName then
                    continue
                end

                local patch = {}
                for field, value in expected do
                    if isUnresolved(data[field]) and data[field] ~= value then
                        patch[field] = value
                    end
                end

                if next(patch) then
                    playerClass:SetValues({ inventoryKey, assetId }, patch)
                    count += TableUtils.Count(patch)
                end
            end
        end
    end

    return count
end

function Tournament.Destroy(self: Class)
    local id = self:GetIdentifier()
    ActiveTournaments[id] = nil
    Information.Tournaments[id] = nil

    self.Brackets:Destroy()
    self.Datastore:Destroy()
    self.Leaderboard:Destroy()

    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

-- Same placement + reward-pool logic as _EvaluateClaim, but sourced from explicit
-- bracket/team/data values instead of a player's profile. Useful for testing claim
-- outcomes against another player's real stored data without needing them online or
-- touching their profile at all. Never grants or persists anything - pure read-only
-- lookup.
function Tournament.PreviewClaimRaw(
    tournamentId: string,
    season: number,
    bracketName: string,
    teamKey: string,
    dataKey: string,
    scoreOverride: number?
)
    local tournament = Tournament.Get(tournamentId)
    if not tournament then
        return nil, `Tournament not initialized`
    end

    local parameters = tournament.Parameters
    local leaderboard = tournament.Leaderboard

    local rewards = Information.Tournaments:GetSeasonRewards(parameters, season)
    if not rewards then
        return nil, `Rewards are not configured for this tournament`
    end

    local globalRank, rank, percentile, teamCount =
        leaderboard:GetTeamPlacementInfo(season, bracketName, teamKey, dataKey)
    local rewardsTable = rewards.Rewards or rewards
    local hasMilestones = rewardsTable and rewardsTable.HighestScore
    if not hasMilestones and not rank and not globalRank and not percentile then
        return nil, `No placement found for that bracket/team/dataKey combination`
    end

    if parameters.CombineSameScoreRanks then
        local lb = leaderboard:LeaderboardGetCached(season, bracketName, false, dataKey) or {}
        local globalLb = leaderboard:LeaderboardGetCached(season, "_GLOBAL", false, dataKey)

        local playerScore
        for _, data in lb do
            if data.key == teamKey then
                playerScore = data.value
                break
            end
        end

        if playerScore then
            rank = 1
            for _, data in lb do
                if data.value > playerScore then
                    rank += 1
                end
            end
            if globalLb then
                globalRank = 1
                for _, data in globalLb do
                    if data.value > playerScore then
                        globalRank += 1
                    end
                end
            end
            local realTeamCount = #lb
            if realTeamCount > 0 then
                percentile = ((realTeamCount - rank + 1) / realTeamCount) * 100
            end
            teamCount = realTeamCount
        end
    end

    local highestScore = scoreOverride or 0
    local rewardPool = Tournament.GetRewardPool(rewardsTable, globalRank, rank, percentile, highestScore)
    if not rewardPool or #rewardPool == 0 then
        return nil, `Failed to get the reward pool - no tier matched`
    end

    return {
        GlobalRank = globalRank,
        Rank = rank,
        Percentile = percentile,
        TeamCount = teamCount,
        HighestScore = highestScore,
        RewardsTable = rewardsTable,
        RewardPool = rewardPool
    }
end

-- External
function Tournament.ClaimReward(
    player: Player,
    tournamentId: string,
    season: number?,
    bypassClaiming: boolean?
): (boolean, string)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false, `Player data not loaded`
    end

    -- if tournamentId == "Release" then return false,
    -- `We are actively looking into Release Tournament Rewards! Please be patient..` end

    if bypassClaiming and not Information:HasCommandAccess(player) then
        return false, `You can't do this!`
    end

    local tournament = Tournament.Get(tournamentId)
    if not tournament then
        return false, `Tournament not initialized`
    end

    local parameters = tournament.Parameters
    local leaderboard = tournament.Leaderboard

    local currentSeason = parameters:GetCurrentSeason()
    local maxSeasons = parameters.MaxSeasons

    local defaultSeason
    if maxSeasons and currentSeason >= maxSeasons then
        defaultSeason = maxSeasons
    else
        defaultSeason = currentSeason - 1
    end

    local seasonNum = season or defaultSeason
    local hasSeasonEnded
    if maxSeasons and seasonNum >= maxSeasons then
        hasSeasonEnded = os.time() >= parameters:GetSeasonEndTime(seasonNum)
    else
        hasSeasonEnded = seasonNum < currentSeason
    end

    if not bypassClaiming and not hasSeasonEnded then
        return false, `This season has not ended yet`
    end

    local seasonKey = tostring(seasonNum)

    local bracketData = parameters:GetPlayerTournamentData(player, seasonNum)
    if not bracketData or not bracketData.BracketName then
        return false, `No tournament data for that season`
    end

    local teamKey = bracketData.TeamKey
    if not teamKey then
        return false, "No team found for that season."
    end

    local dataKey, resetSeason = parameters:GetDataKey(seasonNum)
    local storedDataKey = bracketData.DataKey

    -- If the key was reset during this season, and player's stored key doesn't match
    -- current, their score predates the reset
    if resetSeason and resetSeason == seasonNum and storedDataKey ~= dataKey then
        return false, `Your score was invalidated due to a tournament reset this season.`
    end

    local rewards = Information.Tournaments:GetSeasonRewards(parameters, seasonNum)
    if not rewards then
        return false, `Rewards are not configured for this tournament`
    end

    local globalRank, rank, percentile, teamCount =
        leaderboard:GetTeamPlacementInfo(seasonNum, bracketData.BracketName, teamKey, storedDataKey)
    local rewardsTable = rewards.Rewards or rewards
    local hasMilestones = rewardsTable and rewardsTable.HighestScore
    if not hasMilestones and not rank and not globalRank and not percentile then
        -- If they have a score > 0, and are not ranked at all, give them lowest
        -- percentile.
        local hasRealScore = bracketData.HighestScore and bracketData.HighestScore > 0
        if hasRealScore and rewardsTable.Percentile then
            local lowestTier = rewardsTable.Percentile[#rewardsTable.Percentile]
            if lowestTier and lowestTier.MinPercent == 0 then
                percentile = lowestTier.MinPercent
            else
                return false, `No placement found for that season`
            end
        else
            return false, `No placement found for that season`
        end
    end

    -- For tournaments, where same exact scores will result in the same ranking/placement
    if parameters.CombineSameScoreRanks then
        local lb = leaderboard:LeaderboardGetCached(seasonNum, bracketData.BracketName, false, storedDataKey) or {}
        local globalLb = leaderboard:LeaderboardGetCached(seasonNum, "_GLOBAL", false, storedDataKey)

        local playerScore
        for _, data in lb do
            if data.key == teamKey then
                playerScore = data.value
                break
            end
        end

        if playerScore then
            rank = 1
            for _, data in lb do
                if data.value > playerScore then
                    rank += 1
                end
            end

            if globalLb then
                globalRank = 1
                for _, data in globalLb do
                    if data.value > playerScore then
                        globalRank += 1
                    end
                end
            end

            local realTeamCount = #lb
            if realTeamCount > 0 then
                percentile = ((realTeamCount - rank + 1) / realTeamCount) * 100
            end
            teamCount = realTeamCount
        end
    end

    local seasonEndTime = parameters:GetSeasonEndTime(seasonNum)
    local now = os.time()
    local secondsSinceEnd = now - seasonEndTime

    if not bypassClaiming and secondsSinceEnd < SEASON_CLAIM_WINDOW then
        local secondsLeft = SEASON_CLAIM_WINDOW - secondsSinceEnd
        local minutesLeft = math.ceil(secondsLeft / 60)
        local reason = minutesLeft <= 1 and `Please wait 1 more minute before trying to claim season rewards!`
            or `Please wait {minutesLeft} more minutes after the season ends before claiming!`
        return false, reason
    end

    local tournamentData = playerClass.Replica.Data.TournamentData
    local historyById = tournamentData.History and tournamentData.History[tournamentId]
    local history = historyById and historyById[seasonKey]
    if not bypassClaiming and not history then
        return false, `Couldn't find this seasons data! If you are eligible for rewards try rejoining.`
    end
    if not bypassClaiming and history and history.IsClaimed then
        return false, `You already claimed this season's reward!`
    end

    local highestScore = (history and history.HighestScore) or (bracketData and bracketData.HighestScore) or 0
    local rewardPool = Tournament.GetRewardPool(rewards.Rewards or rewards, globalRank, rank, percentile, highestScore)
    if not rewardPool or #rewardPool == 0 then
        return false, `Failed to get the reward pool for this tournament!`
    end

    for index, reward in rewardPool do
        local data = reward.Data
        if not data then
            continue
        end

        local assetData = TableUtils.Copy(data, true)
        if assetData.Map == true then
            assetData.Map = tournament:GetMap(seasonNum)
        end

        assetData.BracketName = bracketData.BracketName
        assetData.Placement = rank
        assetData.Percentile = percentile
        assetData.GlobalRank = globalRank

        rewardPool[index] = TableUtils.Merge(reward, {
            Data = assetData
        })
    end

    if #rewardPool > 0 then
        local source: Types.RewardSource = {
            SourceType = "Tournament",
            SourceSku = `{tournamentId}_Season:{seasonNum}`
        }
        Nodes.GRANT_REWARDS:InvokeSelf(player, rewardPool, nil, source)
    end

    local entry = history or bracketData or {}
    entry.BracketName = bracketData.BracketName
    entry.TeamKey = teamKey
    entry.Placement = rank
    entry.Percentile = percentile
    entry.GlobalRank = globalRank
    entry.IsClaimed = true

    local seasonDisplayName = Information.Tournaments:GetSeasonDisplayName({ Identifier = tournamentId }, seasonNum)
    playerClass:SendSuccess(`Successfully claimed your S{seasonDisplayName or seasonNum} rewards.`, 4)

    local rankMessage
    local hasGlobalRewards = rewardsTable and rewardsTable.GlobalTop
    if hasGlobalRewards and globalRank and globalRank <= 5 then
        rankMessage = `You placed Rank #{globalRank} globally!`
    elseif rank then
        local topPercent = math.max(1, math.ceil(100 - percentile))
        rankMessage = `You placed Rank #{rank} in your bracket!`
    elseif percentile then
        local topPercent = math.max(1, math.ceil(100 - percentile))
        rankMessage = `You were in the Top {topPercent}% of your bracket!`
    end
    if rankMessage then
        playerClass:SendSuccess(rankMessage, 5)
    end

    playerClass:ReconcileSet({ "TournamentData", "History", tournamentId, seasonKey }, entry)

    return true
end

-- Return's rewards depending on global rank, rank, and percentile
function Tournament.GetRewardPool(
    rewards: {},
    globalRank: number,
    rank: number,
    percentile: number,
    highestScore: number?
)
    local pool = {}

    local function appendRewards(list)
        for _, reward in list do
            table.insert(pool, reward)
        end
    end

    if highestScore and rewards.HighestScore then
        for _, tier in rewards.HighestScore do
            if highestScore >= tier.Score then
                appendRewards(tier.Rewards)
            end
        end
    end

    if globalRank and rewards.GlobalTop then
        for _, tier in rewards.GlobalTop do
            if globalRank <= tier.Rank then
                appendRewards(tier.Rewards)
                break
            end
        end
    end

    local hasClaimedTop = false
    if rank and rewards.Top then
        for _, tier in rewards.Top do
            if rank <= tier.Rank then
                hasClaimedTop = true
                appendRewards(tier.Rewards)
                break
            end
        end
    end

    if percentile and rewards.Percentile and not hasClaimedTop then
        for _, tier in rewards.Percentile do
            if percentile >= tier.MinPercent and percentile <= tier.MaxPercent then
                appendRewards(tier.Rewards)
                break
            end
        end
    end

    return pool
end

function Tournament.Get(identifier: string): Class?
    if not ActiveTournaments[identifier] then
        warn(`Tournament: [{identifier}], not initialized!`, ActiveTournaments)
    end
    return ActiveTournaments[identifier]
end

function Tournament.GetAll(): { Class? }
    return ActiveTournaments
end

return Tournament
