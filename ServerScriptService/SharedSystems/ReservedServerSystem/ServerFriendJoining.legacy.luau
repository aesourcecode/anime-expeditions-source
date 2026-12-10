local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = require(game.ServerStorage.Modules.CloudServices).MessagingService
local MemoryStoreService = require(game.ServerStorage.Modules.CloudServices).MemoryStoreService
local TeleportService = game:GetService("TeleportService")
local ServerStorage = game:GetService("ServerStorage")
local PlayersService = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Nodes = require(ReplicatedStorage.Nodes)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local TeleportUtils = require(ReplicatedStorage.Shared.TeleportUtil)
local ResponseMap = MemoryStoreService:GetHashMap("ReservedServerResponses")

local RESPONSE_EXPIRATION = 30
local RESPONSE_POLL_ATTEMPTS = 5
local RESPONSE_POLL_INTERVAL = 1

local FAILURE_MESSAGES = {
    NotJoinable = `Your friend isn't in a joinable server!`,
    FriendJoiningDisabled = `Your friend's server doesn't allow joining!`,
    ServerFull = `Your friend's server is full!`
}

local function getResponseKey(sentFromID: string, requestedID: string, requestTime: number): string
    return `{sentFromID}_{requestedID}_{requestTime}`
end

MessagingService:SubscribeAsync("getReservedServer", function(message)
    local sentFrom = message.Data.SentFrom
    local requestedPlayerId = message.Data.RequestedPlayer
    local spectateRequest = message.Data.SpectateRequest
    local requestTime = message.Data.RequestTime

    local requestedPlayer = PlayersService:GetPlayerByUserId(tonumber(requestedPlayerId))
    if not requestedPlayer then
        return
    end

    local responseKey = getResponseKey(sentFrom, requestedPlayerId, requestTime)

    local function respond(payload)
        pcall(function()
            ResponseMap:SetAsync(responseKey, payload, RESPONSE_EXPIRATION)
        end)
    end

    local joinData = requestedPlayer:GetJoinData()
    local teleportData = joinData and joinData.TeleportData
    if not teleportData or not teleportData.AccessCode then
        return respond({ Success = false, Reason = "NotJoinable" })
    end

    -- Verify setting
    local playerClass = PlayerClasses[requestedPlayer]

    if spectateRequest then
        if not playerClass or playerClass:GetSettingValue("AllowFriendsToJoin") ~= true then
            return respond({ Success = false, Reason = "FriendJoiningDisabled" })
        end
    end

    -- Verify gamemode max players
    local gameClass = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(requestedPlayer)
    if not gameClass then
        return respond({ Success = false, Reason = "NotJoinable" })
    end

    local gameParameters = gameClass:GetParameters()
    local gamemode = gameParameters.Gamemode
    local gamemodeInfo = Information.Maps.GamemodeTypes[gamemode]
    local maxPlayers = gamemodeInfo.MaxPlayers or 1

    if gamemode == "Event" then
        local eventClass = Nodes.EVENT_GET:InvokeSelf(gameParameters.EventId)
        local eventInfo = eventClass and eventClass.EventInfo
        maxPlayers = eventInfo and eventInfo.MaxPlayers or maxPlayers
    end

    if not gamemodeInfo or gamemodeInfo.MaxPlayers <= 1 or gamemodeInfo.DisableFriendJoining then
        return respond({ Success = false, Reason = "FriendJoiningDisabled" })
    end

    if #gameClass:GetPlayers() >= gamemodeInfo.MaxPlayers then
        return respond({ Success = false, Reason = "ServerFull" })
    end

    respond({
        Success = true,
        FromPrivateServer = teleportData.FromPrivateServer,
        ServerId = teleportData.ServerId,
        AccessCode = teleportData.AccessCode
    })
end)

local function verifyFriend(player: Player, friendId: number)
    if not GeneralUtils:VerifyNumber(friendId) then
        return
    end

    local success, isFriends = pcall(function()
        return player:IsFriendsWithAsync(friendId)
    end)
    if not success or not isFriends then
        return
    end

    return true
end

local function getUserIdFromUsername(username: string): number?
    if not GeneralUtils:VerifyString(username) then
        return
    end

    local player: Player? = PlayersService:FindFirstChild(username)
    if player then
        return player.UserId
    end

    local success, result = pcall(PlayersService.GetUserIdFromNameAsync, PlayersService, username)
    if success and result then
        return result
    end
end

local function requestPlayerGame(sentFrom: Player, requestedPlayerId: number, requestSpectate: boolean)
    local sentFromID = tostring(sentFrom.UserId)
    local requestedID = tostring(requestedPlayerId)
    local requestTime = os.time()
    local responseKey = getResponseKey(sentFromID, requestedID, requestTime)

    local published = pcall(function()
        MessagingService:PublishAsync("getReservedServer", {
            SentFrom = sentFromID,
            RequestedPlayer = requestedID,
            SpectateRequest = requestSpectate,
            RequestTime = requestTime
        })
    end)
    if not published then
        return
    end

    for _ = 1, RESPONSE_POLL_ATTEMPTS do
        task.wait(RESPONSE_POLL_INTERVAL)

        local success, response = pcall(function()
            return ResponseMap:GetAsync(responseKey)
        end)

        if success and response then
            pcall(function()
                ResponseMap:RemoveAsync(responseKey)
            end)

            if response.Success == true then
                return response
            end

            return nil, response.Reason
        end
    end
end

Nodes.REQUEST_FRIEND_ACTIVITY:HandleRequest(function(player: Player, requestedPlayerId: number)
    local isFriend = verifyFriend(player, requestedPlayerId)
    if not isFriend then
        return
    end

    local success, err, _currentInstance, placeId, jobId = pcall(function()
        return TeleportService:GetPlayerPlaceInstanceAsync(requestedPlayerId)
    end)

    if success then
        return placeId
    else
        warn(err)
    end
end)

Nodes.REQUEST_JOIN_FRIEND:HandleRequest(function(player: Player, joiningUsername: string)
    local playerClass = PlayerClasses[player]

    if playerClass:IsInAFKChamber() then
        return
    end

    -- Debounce
    if not playerClass:Debounce("RequestJoinFriend", 10) then
        local remainingCd = playerClass:GetDebounceCooldown("RequestJoinFriend", 10)
        playerClass:SendWarning(`Please wait {remainingCd} seconds before trying that again!`)
        return
    end

    -- Fetch user id
    local userId = getUserIdFromUsername(joiningUsername)
    if not userId then
        playerClass:SendWarning(`Unable to find player with that username!`)
        return
    end

    -- Verify friend
    local isFriend = verifyFriend(player, userId)
    if not isFriend then
        playerClass:SendWarning(`You can only join friends!`)
        return
    end

    -- Fetch other player game data
    local respond, failureReason = requestPlayerGame(player, userId, true)
    if not respond then
        playerClass:SendWarning(FAILURE_MESSAGES[failureReason] or `Unable to join friend's server!`)
        return
    end

    local accessCode = respond.AccessCode
    local teleportOptions = Instance.new("TeleportOptions")
    teleportOptions.ReservedServerAccessCode = accessCode
    teleportOptions:SetTeleportData({
        FromPrivateServer = respond.FromPrivateServer,
        AccessCode = accessCode,
        ServerId = respond.ServerId,
        JoinedFriend = true
    })

    local success, result = TeleportUtils:SafeTeleport(game.PlaceId, { player }, teleportOptions)
    if not success then
        warn(result)
    end
end)

Nodes.GET_USERID_FROM_NAME:IgnoreClient()
Nodes.GET_USERID_FROM_NAME:Connect(getUserIdFromUsername)

Nodes.GET_OTHER_PLAYER_GAME_DATA:IgnoreClient()
Nodes.GET_OTHER_PLAYER_GAME_DATA:Connect(function(sentFrom: Player, requestedPlayerId: number, requestSpectate: boolean)
    local playerClass = PlayerClasses[sentFrom]
    if playerClass and not playerClass:Debounce("GetOtherPlayerGameData", 5) then
        return
    end

    return requestPlayerGame(sentFrom, requestedPlayerId, requestSpectate)
end)
