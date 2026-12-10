local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TeleportService = game:GetService("TeleportService")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local TeleportUtil = require(ReplicatedStorage.Shared.TeleportUtil)
local FusionUtils = require(ReplicatedStorage.FusionPackage.Utils)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

const WARNING_INTERVAL = 60
const MAX_SPREAD_DELAY = 0.5

local restartThread

local function isGameActive(): boolean
    for _, playerClass in PlayerClasses do
        local currentGame = playerClass:GetCurrentGame()
        if not currentGame then
            continue
        end

        if currentGame:IsActive() then
            return true
        end
    end
    return false
end

local function warnPlayers(message: string, lifetime: number?)
    for _, playerClass in PlayerClasses do
        playerClass:SendWarning(message, lifetime or 10)
    end
end

local function scheduleRestart(restartTime, source, attributes)
    if restartThread then
        task.cancel(restartThread)
        restartThread = nil
    end

    restartThread = task.spawn(function()
        Nodes.SERVER_RESTART_SCHEDULED:Set(true)

        -- Option to wait for games to be done before restarting.
        local yieldGames = attributes and attributes.YieldGames
        if yieldGames then
            local gameActive = isGameActive()
            local restartDelay = gameActive and 5
            if gameActive then
                warnPlayers(`Server restart scheduled!`)

                while isGameActive() == true do
                    task.wait(5)
                end
            end
        end

        local restartDelay = restartTime.UnixTimestamp - os.time()
        local spreadDelay = math.round(restartDelay * math.random()) * MAX_SPREAD_DELAY
        local spreadUnix = os.time() + (restartDelay * (1 - MAX_SPREAD_DELAY)) + spreadDelay

        while os.time() < spreadUnix do
            local timeLeft = spreadUnix - os.time()
            local formattedTime = FusionUtils.formatTime(timeLeft, 2, "Short")
            local yieldTime = math.min(timeLeft, WARNING_INTERVAL)
            warnPlayers(`Restarting server in {formattedTime}!`, yieldTime)
            task.wait(yieldTime)
        end

        -- Don't cancel restarts past this point
        restartThread = nil

        local fromPrivateServer = (game.PrivateServerId ~= "")
        local accessCode

        if fromPrivateServer then
            local success, reserveResult = pcall(function()
                return TeleportService:ReserveServerAsync(game.PlaceId)
            end)
            if success and reserveResult then
                accessCode = reserveResult
            end
        end

        local teleportOptions = Instance.new("TeleportOptions")
        if accessCode then
            teleportOptions.ReservedServerAccessCode = accessCode
        end

        teleportOptions:SetTeleportData({
            FromPrivateServer = fromPrivateServer
        })
        TeleportUtil:SafeTeleport(game.PlaceId, Players:GetPlayers(), teleportOptions)
    end)
end

game.ServerRestartScheduled:Connect(scheduleRestart)
