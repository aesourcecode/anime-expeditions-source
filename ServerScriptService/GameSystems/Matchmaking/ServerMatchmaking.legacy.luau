local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local Information = require(ReplicatedStorage.Shared.Information)

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local MatchmakingService = require(ServerStorage.Modules.MatchmakingService)
local PartyClass = require(ServerStorage.Modules.PartyClass)

-- task.spawn(function() MatchmakingService:RunStress() end)

--[[
    To set certain matchmaking queue ids, set MatchmakingParseQueueId in the Gamemodes module
    !! This is needed for gamemodes with specific arguments
]]

local DEFAULT_QUEUE_SIZE = 2
local DEBOUNCE_TIME = 2

local function enterMatchmaking(player: Player, queueData: Types.QueueData?)
    if RunService:IsStudio() then
        warn(queueData)
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    if playerClass:IsInAFKChamber() then
        warn(`Tried to queue matchmaking while in afk chamber!`)
        return
    end

    if not playerClass:Debounce("EnterMatchmaking", DEBOUNCE_TIME) then
        playerClass:SendWarning(`Please wait before trying that again!`)
        return
    end

    if MatchmakingService:InJoinRequest(player) then
        return
    end

    local queueData: Types.QueueData = queueData or {}
    local gamemode = queueData.Gamemode
    local gamemodeInfo = Information.Maps.GamemodeTypes[gamemode] or {}
    local maxPlayers = gamemodeInfo.MaxPlayers or 1

    if gamemode == "Event" then
        local eventClass = Nodes.EVENT_GET:InvokeSelf(queueData.EventId)
        local eventInfo = eventClass and eventClass.EventInfo
        maxPlayers = eventInfo and eventInfo.MaxPlayers or maxPlayers
    end

    if not gamemodeInfo.MatchmakingEnabled or maxPlayers <= 1 then
        playerClass:SendWarning("This gamemode does not support matchmaking!")
        return
    end

    local canAccess, result = PartyClass.VerifyAccess(player, { player }, queueData)
    if not canAccess then
        playerClass:SendWarning("You cannot enter that stage yet!")
        return
    end

    local party = PartyClass.GetParty(player)
    if party and #party:GetPlayers() > 1 then
        playerClass:SendWarning("You can't matchmake with a party!")
        return
    end

    local mapName = queueData.MapName
    local actName = queueData.ActName
    local difficulty = queueData.Difficulty
    local queueId = `{game.GameId}-{gamemode}-{mapName}-{actName}-{difficulty}`

    if gamemodeInfo.MatchmakingParseQueueId then
        queueId = gamemodeInfo.MatchmakingParseQueueId(player, queueData, queueId)
    end

    if not queueData.HostUserId then
        queueData.HostUserId = player.UserId
    end

    local queueInfo = {
        Id = gamemode .. queueId,
        Size = gamemodeInfo.MaxPlayers or DEFAULT_QUEUE_SIZE
    }
    MatchmakingService:StartJoinRequest(queueInfo, player, {
        HandleMatchTeleport = function(reserveServerId: string)
            Nodes.TELEPORT_TO_GAME:FireSelf({ player }, queueData, reserveServerId)
        end,
        MatchFound = function()
            playerClass:SessionSet({ "MatchmakingFound" }, true)
        end,
        JoinedQueue = function()
            playerClass:SessionSet({ "Matchmaking" }, true)
            playerClass:SessionSet({ "MatchmakingFound" }, nil)
        end,
        OnMatchmakingFailed = function(reason: string)
            warn(`Matchmaking gave up: {reason}`)

            if playerClass then
                playerClass:SessionSet({ "Matchmaking" }, nil)
                playerClass:SessionSet({ "MatchmakingFound" }, nil)
                playerClass:SendWarning("Matchmaking failed, please try again.")
            end
        end
    })
    return true
end

local function leaveMatchmaking(player)
    local playerClass = PlayerClasses[player]
    if playerClass then
        playerClass:SessionSet({ "Matchmaking" }, nil)
        playerClass:SessionSet({ "MatchmakingFound" }, nil)
    end

    if MatchmakingService:InJoinRequest(player) then
        MatchmakingService:CancelCurrentJoinRequest(player)
        return true
    end
end

-- Server
Nodes.END_MATCHMAKING:IgnoreClient()
Nodes.END_MATCHMAKING:Connect(leaveMatchmaking)

-- Client
Nodes.REQUEST_ENTER_MATCHMAKING:HandleRequest(enterMatchmaking)
Nodes.REQUEST_LEAVE_MATCHMAKING:HandleRequest(leaveMatchmaking)

Players.PlayerRemoving:Connect(function(player)
    if MatchmakingService:InJoinRequest(player) then
        MatchmakingService:CancelCurrentJoinRequest(player)
    end
end)
