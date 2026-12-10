local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(script.Parent.Config)
local Controller = require(script.Parent.Controller)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Policy = require(script.Parent.Policy)

local Service = {}
local bindings = {}
local attempts = {}
local readyTimes = {}
local serviceMaid

-- Eligibility and controller ownership
local function getMatch(player: Player)
    for _, match in Nodes.GET_ACTIVE_GAMES:InvokeSelf() or {} do
        if match:GetGamePlayer(player) then
            return match
        end
    end
    return nil
end

local function startGuide(match, player: Player, replay: boolean)
    local existing = match.GameMaid.FirstMatchGuide
    if existing and not existing.Destroyed and existing.Player == player then
        if replay then
            existing:RequestReplay()
            Nodes.FIRST_MATCH_GUIDE_READY:FireClient(player)
        end
        return existing
    end

    -- Release an older lesson before acquiring a new pause lease.
    match.GameMaid.FirstMatchGuide = nil
    local controller = Controller.new(match, player, {
        LastReadyAt = readyTimes[player],
        OnCompleted = function()
            local playerClass = PlayerClasses[player]
            if playerClass and playerClass:Get({ "FirstMatchGuideReplayPending" }) == true then
                playerClass:ReconcileSet({ "FirstMatchGuideReplayPending" }, false)
            end
        end
    })
    match.GameMaid.FirstMatchGuide = controller
    attempts[match] = match.AttemptID
    if replay then
        controller:RequestReplay()
    end
    Nodes.FIRST_MATCH_GUIDE_READY:FireClient(player)
    return controller
end

local function tryStart(match)
    if not Config.Enabled or not match:IsActive() or match.Ending or not match.GameMaid then
        return
    end
    if not Config.AllowedGamemodes[match:GetGamemode()] then
        return
    end

    local players = match:GetPlayers()
    if #players ~= 1 then
        return
    end
    local player = players[1]
    local playerClass = PlayerClasses[player]
    -- The tutorial teaches these lessons itself while it is running.
    if playerClass and playerClass:Get({ "Tutorial", "Status" }) == "Active" then
        return
    end
    local onboarding = playerClass and playerClass:Get({ "FunnelEventLog", "Onboarding" })
    local replay = playerClass and playerClass:Get({ "FirstMatchGuideReplayPending" }) == true
    if not Policy.IsEligible(#players, playerClass ~= nil, onboarding, replay) then
        return
    end
    if attempts[match] == match.AttemptID then
        return
    end

    startGuide(match, player, replay == true)
end

local function bindGame(match)
    if bindings[match] then
        return
    end
    local maid = Maid.new()
    bindings[match] = maid
    match.Maid.FirstMatchGuideBinding = maid
    maid:GiveTask(match.GameStarted:Connect(function()
        tryStart(match)
    end))
    maid:GiveTask(function()
        bindings[match] = nil
        attempts[match] = nil
    end)
    tryStart(match)
end

-- Server-only admin entry point. A replay has its own saved flag; analytics stay intact.
function Service.Reactivate(player: Player): string
    if not Config.Enabled then
        return "First match guide is disabled in Config."
    end
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return "Player data is still loading. Try again shortly."
    end

    Service.Init()
    playerClass:ReconcileSet({ "FirstMatchGuideReplayPending" }, true)
    local match = getMatch(player)
    if not match or not match:IsActive() or match.Ending or not match.GameMaid then
        return `Guide re-enabled for {player.Name}. It will start in their next solo Story match.`
    end

    -- An explicit admin replay bypasses onboarding and mode gates, but uses normal
    -- triggers.
    local controller
    local success, message = xpcall(function()
        controller = startGuide(match, player, true)
    end, debug.traceback)
    if not success then
        local current = match.GameMaid.FirstMatchGuide
        if current then
            current:Destroy()
        end
        warn(`[FirstMatchGuide] Replay failed: {message}`)
        return "Guide re-enabled, but this match could not start a lesson. See server Output."
    end
    if controller.Prompt then
        return `Guide re-enabled for {player.Name}; guidance is active.`
    end
    return `Guide re-enabled for {player.Name}: {controller.Status or "waiting for the client"}.`
end

-- Lifecycle and client readiness
function Service.Init()
    if serviceMaid or not Config.Enabled then
        return
    end
    serviceMaid = Maid.new()
    Nodes.GAME_STARTED:IgnoreClient()
    Nodes.FIRST_MATCH_GUIDE_STATE:IgnoreClient()
    serviceMaid:GiveTask(Nodes.GAME_STARTED:Connect(bindGame))
    serviceMaid:GiveTask(Nodes.FIRST_MATCH_GUIDE_READY:Connect(function(player: Player)
        local now = os.clock()
        if readyTimes[player] and now - readyTimes[player] < 1 then
            return
        end
        readyTimes[player] = now
        local match = getMatch(player)
        if not match then
            return
        end

        -- Retry eligibility after data/client startup; a missed first check is not
        -- permanent.
        bindGame(match)
        tryStart(match)
        local controller = match.GameMaid and match.GameMaid.FirstMatchGuide
        if controller and not controller.Destroyed and controller.Player == player then
            controller:MarkReady(now)
        end
    end))
    serviceMaid:GiveTask(Players.PlayerRemoving:Connect(function(player: Player)
        readyTimes[player] = nil
    end))
    for _, match in Nodes.GET_ACTIVE_GAMES:InvokeSelf() or {} do
        bindGame(match)
    end
end

function Service.Destroy()
    if not serviceMaid then
        return
    end
    serviceMaid:Destroy()
    serviceMaid = nil
    for match in bindings do
        if match.GameMaid then
            match.GameMaid.FirstMatchGuide = nil
        end
        match.Maid.FirstMatchGuideBinding = nil
    end
    table.clear(bindings)
    table.clear(attempts)
    table.clear(readyTimes)
end

return Service
