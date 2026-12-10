local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped
local scope = scoped(Fusion, State)

ReplicaClient.OnNew("TournamentData", function(replica: ReplicaClient.Replica)
    local tournamentId = replica.Data.Identifier
    local tournamentInfo = replica.Data.Info
    local season = replica.Data.Season

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, Dependencies.TournamentData, tournamentId))

    Information.Tournaments[tournamentId] = tournamentInfo
end)

scope:BindAction("TournamentRequestEnter", function(...)
    Nodes.TOURNAMENT_REQUEST_ENTER:FireServer(...)
end)

scope:BindAction("TournamentTeamInvite", function(tournamentId: string, player: Player)
    Nodes.TOURNAMENT_INVITE_TO_TEAM:FireServer(tournamentId, player.UserId)
end)
scope:BindAction("TournamentTeamKick", function(tournamentId: string, player: Player)
    Nodes.TOURNAMENT_KICK_PLAYER:FireServer(tournamentId, player.UserId)
end)
scope:BindAction("TournamentFinalizeTeam", function(tournamentId: string)
    Nodes.TOURNAMENT_FINALIZE_TEAM:FireServer(tournamentId)
end)
scope:BindAction("TournamentTeamForfeit", function(tournamentId: string)
    Nodes.TOURNAMENT_FORFEIT_TEAM:FireServer(tournamentId)
end)
scope:BindAction("TournamentTeamAcceptInvite", function(tournamentId: string, userId: number)
    Nodes.TOURNAMENT_ACCEPT_INVITE:FireServer(tournamentId, userId)
end)
scope:BindAction("TournamentClaimRewards", function(tournamentId: string, season: number)
    Nodes.TOURNAMENT_CLAIM_SEASON_REWARD:FireServer(tournamentId, season)
end)
scope:BindAction("GetTournamentLeaderboardData", function(tournamentId: string, season: number, bracket: string)
    local requestSignal = Nodes.TOURNAMENT_GET_LEADERBOARD:Request(tournamentId, season, bracket)
    requestSignal:Timeout(10)
    return requestSignal:Wait()
end)
scope:BindAction("GetTournamentPlacement", function(tournamentId: string, season: number, bracket: string)
    local requestSignal = Nodes.TOURNAMENT_GET_PLACEMENT:Request(tournamentId)
    requestSignal:Timeout(15)
    return requestSignal:Wait()
end)
