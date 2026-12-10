local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TournamentClass = require(script.Parent.TournamentClass)
local TournamentsFolder = script.Parent.Tournaments

local Tournaments = {}

local function startTournament(tournamentId: string, overrideDisabled)
    if not tournamentId or Tournaments[tournamentId] or not TournamentsFolder:FindFirstChild(tournamentId) then
        return
    end

    local tournament = require(TournamentsFolder[tournamentId])
    if (not overrideDisabled and tournament.DISABLED) or not tournament.new then
        return
    end
    Tournaments[tournamentId] = tournament.new()
end

local function endTournament(tournamentId: string)
    if not tournamentId or not Tournaments[tournamentId] then
        return
    end
    Tournaments[tournamentId]:Destroy()
    Tournaments[tournamentId] = nil
end

Nodes.TOURNAMENT_START:IgnoreClient()
Nodes.TOURNAMENT_START:Connect(startTournament)

Nodes.TOURNAMENT_END:IgnoreClient()
Nodes.TOURNAMENT_END:Connect(endTournament)

for _, module in TournamentsFolder:GetChildren() do
    if not module:IsA("ModuleScript") then
        continue
    end
    startTournament(module.Name)
end

-- Returns all of a players tourny data
Nodes.TOURNAMENT_GET_INFO:HandleRequest(function(player: Player, tournamentId: string, ...)
    local tournament = TournamentClass.Get(tournamentId)
    if not tournament then
        return
    end
    return tournament:GetPlayerInfo(player, ...)
end)

-- Returns top 100 leaderboard of tourny season & bracket
Nodes.TOURNAMENT_GET_LEADERBOARD:HandleRequest(function(
    player: Player,
    tournamentId: string,
    season: number,
    bracket: string
)
    local tournament = TournamentClass.Get(tournamentId)
    if not tournament then
        return
    end

    local currSeason = tournament.Parameters:GetCurrentSeason()
    if typeof(season) ~= "number" or season < 1 or season > currSeason then
        return
    end
    if bracket ~= "_GLOBAL" and not tonumber(bracket) then
        return
    end

    return tournament:GetLeaderboard(season, bracket)
end)

-- Returns player placement if top 100 or `Unranked`
Nodes.TOURNAMENT_GET_PLACEMENT:HandleRequest(function(player: Player, tournamentId: string, season: number)
    local tournament = TournamentClass.Get(tournamentId)
    if not tournament then
        return
    end

    local currSeason = tournament.Parameters:GetCurrentSeason()
    if typeof(season) ~= "number" or season < 1 or season > currSeason then
        return
    end

    return tournament:GetPlayerPlacement(player, season)
end)

-- Invite player to team to finalize & creates a team
Nodes.TOURNAMENT_INVITE_TO_TEAM:Connect(function(player: Player, tournamentId: string, targetPlayerId: number)
    local playerClass = PlayerClasses[player]
    local tournament = TournamentClass.Get(tournamentId)
    if not playerClass or not tournament then
        return
    end

    local ok, msg = tournament:InvitePlayerToTeam(player, targetPlayerId)
    if not ok and msg then
        playerClass:SendWarning(msg)
    end
end)

-- Accept invite to team before finalize
Nodes.TOURNAMENT_ACCEPT_INVITE:Connect(function(player: Player, tournamentId: string, invitePlayerId: number)
    local playerClass = PlayerClasses[player]
    local tournament = TournamentClass.Get(tournamentId)
    if not playerClass or not tournament then
        return
    end

    local ok, msg = tournament:AcceptPlayerInvite(player, invitePlayerId)
    if not ok and msg then
        playerClass:SendWarning(msg)
    end
end)

-- Kick player from team
Nodes.TOURNAMENT_KICK_PLAYER:Connect(function(player: Player, tournamentId: string, targetPlayerId: number)
    local playerClass = PlayerClasses[player]
    local tournament = TournamentClass.Get(tournamentId)
    if not playerClass or not tournament then
        return
    end

    local ok, msg = tournament:KickPlayerFromTeam(player, targetPlayerId)
    if not ok and msg then
        playerClass:SendWarning(msg)
    end
end)

-- Finalize team into tourny
Nodes.TOURNAMENT_FINALIZE_TEAM:Connect(function(player: Player, tournamentId: string)
    local playerClass = PlayerClasses[player]
    local tournament = TournamentClass.Get(tournamentId)
    if not playerClass or not tournament then
        return
    end

    local ok, msg = tournament:FinalizeTeam(player)
    if not ok then
        if msg then
            playerClass:SendWarning(msg)
        end
        return
    end

    playerClass:SendMessage("Tournament team finalized!")
    return true
end)

-- Forfeit team from tourny
Nodes.TOURNAMENT_FORFEIT_TEAM:Connect(function(player: Player, tournamentId: string)
    local tournament = TournamentClass.Get(tournamentId)
    local playerClass = PlayerClasses[player]
    if not playerClass or not tournament then
        return
    end

    local ok, msg = tournament:ForfeitTeam(player)
    if not ok then
        if msg then
            playerClass:SendWarning(msg)
        end
        return
    end

    return true
end)

-- Claim season reward in tourny
local Claimed = {}
Nodes.TOURNAMENT_CLAIM_SEASON_REWARD:Connect(function(player: Player, tournamentId: string, season: number?)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if Claimed[player] then
        playerClass:SendWarning(`Already processing your season reward, please wait...`)
        return
    end
    Claimed[player] = true

    local seasonDisplay = Information.Tournaments:GetSeasonDisplayName({ Identifier = tournamentId }, season)
    print(tournamentId, season)

    if seasonDisplay ~= nil then
        playerClass:SendSuccess(`Attempting to claim season {seasonDisplay} reward..`, 4)
    else
        playerClass:SendSuccess(`Attempting to claim previous season reward..`, 4)
    end

    local ok, msg = TournamentClass.ClaimReward(player, tournamentId, season)
    Claimed[player] = nil
    if not ok then
        if msg then
            playerClass:SendWarning(msg)
        end
        return
    end

    return true
end)

-- this is good if we decide to do request when clicking in specific gamemode
local RequestedTournaments: { [Player]: { [string]: string } } = {}

Nodes.TOURNAMENT_REQUEST_ENTER:Connect(function(player: Player?)
    warn(`TOURNAMENT_REQUEST_ENTER received from {player}`)

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    local processed = RequestedTournaments[player]

    if not processed then
        processed = {}
        RequestedTournaments[player] = processed
    end

    for tournamentId, tournament in TournamentClass.GetAll() do
        local currentSeason = tournament.Parameters:GetCurrentSeason() or 1
        local currentDataKey = tournament.Parameters:GetDataKey(currentSeason)
        local processedKey = `{currentSeason}_{currentDataKey}`

        if processed[tournamentId] == processedKey then
            continue
        end
        processed[tournamentId] = processedKey

        tournament:OnPlayerAdded(player, playerClass)
    end
end)

Players.PlayerRemoving:Connect(function(player: Player?)
    RequestedTournaments[player] = nil
end)
