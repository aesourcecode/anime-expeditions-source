local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)

local MATCHMAKING_SERVER = "https://matchmaking.anime-expeditions-matchmaking.com"
local PLACE_ID = game.PlaceId

-- Secrets dont work in studio, unless created locally
local function getApiKey()
    -- Local files can't have secrets, so there's nothing to look up.
    if Utils:IsLocalFile() then
        return ""
    end

    local success, result = pcall(function()
        return HttpService:GetSecret("AWS_KEY")
    end)

    if not success then
        warn(result)
        return ""
    end

    return result
end

local API_KEY_SECRET = getApiKey()
local MAX_RETRY_QUEUE = 5
local MatchmakingService = {}
MatchmakingService.Username = "Matchmaking"

local function getRequest(endpoint)
    if API_KEY_SECRET == "" then
        warn(`Matchmaking is disabled due to no API Key.`)
        return
    end

    local success, result = pcall(function()
        return HttpService:GetAsync(MATCHMAKING_SERVER .. endpoint, false, { ["X-Api-Key"] = API_KEY_SECRET })
    end)

    if success then
        return HttpService:JSONDecode(result)
    else
        warn("GET request failed:", result)
        return nil
    end
end

local function postRequest(endpoint, data)
    if API_KEY_SECRET == "" then
        warn(`Matchmaking is disabled due to no API Key.`)
        return
    end

    data.username = MatchmakingService.Username

    local success, result = pcall(function()
        return HttpService:PostAsync(
            MATCHMAKING_SERVER .. endpoint,
            HttpService:JSONEncode(data),
            Enum.HttpContentType.ApplicationJson,
            false,
            { ["X-Api-Key"] = API_KEY_SECRET }
        )
    end)

    if success then
        if result == "OK" then
            return true
        else
            return HttpService:JSONDecode(result)
        end
    else
        warn("POST request failed:", result)
        return nil
    end
end

type MatchmakingData = {
    Id: string,
    Size: number,
    PlaceId: number?,
    UpdateRate: number?,
    DontReserveServer: boolean?
}

type MatchmakingCallbacks = {
    MatchFound: () -> nil,
    HandleMatchTeleport: (reserveServerId: string) -> nil,
    JoinedQueue: () -> nil,
    OnHostMatchFound: () -> nil,
    OnMatchmakingFailed: (reason: string) -> nil
}

local ExistingJoinRequest = {}
local ExistingMatchmakingId = {}

function MatchmakingService:InJoinRequest(player)
    return ExistingJoinRequest[player] ~= nil
end

function MatchmakingService:StartJoinRequest(data: MatchmakingData, player, callbacks: MatchmakingCallbacks)
    if API_KEY_SECRET == "" then
        warn(`Matchmaking is disabled due to no API Key.`)
        return
    end

    -- Retry if matchmaking keeps failing, bail if retries exceed the limit.
    local retryCount = data.retryCount or 0
    if retryCount >= MAX_RETRY_QUEUE then
        warn(`matchmaking failed after maximum retry attempts for {player.Name}.`)
        if callbacks and callbacks.OnMatchmakingFailed then
            task.spawn(callbacks.OnMatchmakingFailed, "max retries")
        end
        return
    end

    callbacks = callbacks or {}
    if ExistingJoinRequest[player] then
        task.cancel(ExistingJoinRequest[player])
        ExistingJoinRequest[player] = nil
    end

    ExistingMatchmakingId[player] = data.Id or "Default"

    ExistingJoinRequest[player] = task.spawn(function()
        local function requeue(reason: string)
            warn(`matchmaking requeue for {player.Name}, reason: {reason}, attempt {retryCount + 1}`)
            ExistingJoinRequest[player] = nil
            ExistingMatchmakingId[player] = nil
            data.retryCount = retryCount + 1
            MatchmakingService:StartJoinRequest(data, player, callbacks)
        end

        local joinResult = postRequest("/join-queue", {
            userId = player.UserId,
            matchmakingId = data.Id or "Default",
            matchSize = data.Size
        })

        if not joinResult then
            requeue(`join-queue request failed for {player.Name}, attempting to queue`)
            return
        end

        local function cb(cbName: string, ...)
            if callbacks[cbName] then
                task.spawn(callbacks[cbName], ...)
                return true
            else
                return false
            end
        end

        cb("JoinedQueue")

        local function matchFound(reserveId, matchId)
            postRequest("/clear-match", {
                userId = player.UserId
            })

            cb("MatchFound")
            local function tp()
                TeleportService:TeleportToPrivateServer(data.PlaceId or PLACE_ID, reserveId, { player })
            end
            if not cb("HandleMatchTeleport", reserveId, tp, matchId) then
                tp()
            end
        end

        local wasInMatch = false
        local failures = 0
        local MAX_FAIL = 5
        while player and player.Parent == Players do
            local status = getRequest("/getmatchstatus/" .. (data.Id or "Default") .. "/" .. player.UserId)
            if status then
                failures = 0

                if status.ReservedServerReady and status.ReserveServerId then
                    matchFound(status.ReserveServerId, status.matchId)
                    break
                elseif status.ShouldCreateReservedServer and status.matchId then
                    wasInMatch = true

                    local reservedCode
                    if data.DontReserveServer then
                        reservedCode = HttpService:GenerateGUID(false)
                    else
                        local success, reserveResult = pcall(function()
                            return TeleportService:ReserveServerAsync(data.PlaceId or PLACE_ID)
                        end)

                        if not success then
                            requeue(`ReserveServerAsync failed: {reserveResult}, attempting to requeue player.`)
                            return
                        end

                        reservedCode = reserveResult
                    end
                    local setResult = postRequest("/set-reserve-server", {
                        matchmakingId = data.Id or "Default",
                        matchId = status.matchId,
                        reservedCode = reservedCode
                    })

                    if not setResult then
                        requeue(`set-reserve-server failed for {player.Name}, attempting to requeue player.`)
                        return
                    end

                    matchFound(reservedCode, status.matchId)
                    if callbacks then
                        if callbacks._hostInitted == nil and callbacks.OnHostMatchFound then
                            callbacks._hostInitted = true
                            task.spawn(callbacks.OnHostMatchFound, reservedCode, status.matchId)
                        end
                    end
                    break
                elseif status.inMatch == true then
                    wasInMatch = true
                elseif status.inMatch == false and wasInMatch then
                    requeue(`match expired for {player.Name}, attemping to requeue player.`)
                    return
                end
            else
                failures += 1
                if failures >= MAX_FAIL then
                    requeue(`status poll failed {MAX_FAIL} times in a row for {player.Name}`)
                    return
                end
            end

            task.wait((data.UpdateRate or 5) + math.random() * 1.5) -- jitterer
        end
        ExistingJoinRequest[player] = nil
        ExistingMatchmakingId[player] = nil
    end)
end

function MatchmakingService:CancelCurrentJoinRequest(player)
    if ExistingJoinRequest[player] then
        task.cancel(ExistingJoinRequest[player])
        ExistingJoinRequest[player] = nil
    end

    postRequest("/leave-queue", {
        userId = player.UserId,
        matchmakingId = ExistingMatchmakingId[player] or "Default"
    })
    ExistingMatchmakingId[player] = nil
end

function MatchmakingService:RunStress()
    if API_KEY_SECRET == "" then
        warn(`Matchmaking is disabled due to no API Key.`)
        return
    end

    -- Test to keep in background of game to just test requests
    while task.wait(2) do
        local id = math.random(1, 100000000)
        task.spawn(function()
            postRequest("/join-queue", {
                userId = id,
                matchmakingId = "Default",
                matchSize = 2
            })
        end)

        task.wait(1)
        task.spawn(function()
            local status = getRequest("/getmatchstatus/Default/" .. id)
        end)
    end

    -- while task.wait(60/300) do local id= math.random(1,100000000) task.spawn(function()
    -- postRequest("/join-queue", { userId = id, matchmakingId = "Default", matchSize = 2
    -- }) end)

    --  task.wait(60/300) task.spawn(function() local status = getRequest(
    --  "/getmatchstatus/" .. Session.ApiKey .. "/" .. ("Default") .. "/" .. id ) if
    --  status then end end) end
end

return MatchmakingService
