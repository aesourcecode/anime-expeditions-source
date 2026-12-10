local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage:WaitForChild("Actions"))
local ClientData = require(FusionPackage.ClientData)
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Images = require(FusionPackage:WaitForChild("Images"))
local ImportBatcher = require(FusionPackage.Utils.ImportBatcher)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Shared = require(FusionPackage:WaitForChild("Shared"))
local State = require(FusionPackage:WaitForChild("State"))
local peek = Fusion.peek
local gamePlayerReplica, gameReplica

local Components = {
    ConfirmationPrompt = require(FusionPackage.Components.Prompts.Confirmation)
}

local scope = Fusion.scoped(Fusion, State, Components)

local function promptRestartGameConfirmation(): boolean
    local thread = coroutine.running()

    scope:ConfirmationPrompt({
        Title = `Restart Confirmation`,
        Text = `Are you sure you would like to restart this game?`,
        DeclineText = `Restart`,
        Icon = Images.Icons_26px.Change,
        StackOrder = 100,

        OnDecline = function()
            coroutine.resume(thread, true)
        end,
        OnCancel = function()
            coroutine.resume(thread, false)
        end
    })

    return coroutine.yield(thread)
end

local function promptReturnToLobbyConfirmation(): boolean
    local thread = coroutine.running()

    scope:ConfirmationPrompt({
        Title = `Exit Confirmation`,
        Text = `Are you sure you would like to exit this game?`,
        SubText = if peek(Shared.IsGameActive) then "You will lose the results of this current game!" else nil,
        DeclineText = `Return to Lobby`,
        Icon = Images.Icons_26px.Exit,
        StackOrder = 100,
        UniqueID = "ReturnToLobby",

        OnDecline = function()
            coroutine.resume(thread, true)
        end,
        OnCancel = function()
            coroutine.resume(thread, false)
        end
    })

    return coroutine.yield(thread)
end

local function promptResurrectionPending()
    local thread = coroutine.running()

    scope:ConfirmationPrompt({
        Title = `Restart Rejected`,
        Text = `You can't give up early!`,
        SubText = `Let them reach the base. This trial isn't over yet.`,
        AcceptText = `I understand`,
        Icon = Images.Icons_26px.Change,
        StackOrder = 100,

        OnAccept = function()
            coroutine.resume(thread)
        end,
        OnCancel = function()
            coroutine.resume(thread)
        end
    })

    coroutine.yield(thread)
end

local function isResurrectionRestartBlocked(replica): boolean
    if not replica.Data.Active then
        return false
    end
    local parameters = replica.Data.Parameters
    if not parameters or parameters.Gamemode ~= "IchigoResurrection" then
        return false
    end
    local resurrection = replica.Data.Resurrection
    local phase = resurrection and resurrection.Phase
    return phase ~= "Awakened" and phase ~= "Failed"
end

-- Replicas
ReplicaClient.OnNew("GameState", function(replica: ReplicaClient.Replica)
    local scope = Fusion.scoped(Fusion, State)
    gameReplica = replica
    ClientData.Game:Set(replica)

    ImportBatcher.TrackRootReplica(replica, {
        Interval = 1 / 10,
        MaxStateDepth = 1,
        Label = "GameState",

        Set = Dependencies.SetGameState,
        SetPath = Dependencies.SetGameStatePath
    })

    local function onIntermission(intermissionTime: number)
        Dependencies.IntermissionStart:set(replica.Data.GameTime)
        Dependencies.IntermissionTime:set(intermissionTime)
    end

    replica.OnClientEvent:Connect(function(action: string, ...)
        if action == "Intermission" then
            onIntermission(...)
        end
    end)

    -- Actions
    scope:BindAction("GameNext", function()
        replica:FireServer("Next")
    end)
    scope:BindAction("GameRestart", function(skipPrompt: true?)
        if not skipPrompt and isResurrectionRestartBlocked(replica) then
            promptResurrectionPending()
            return false
        end
        local isConfirmed = skipPrompt or promptRestartGameConfirmation()
        if isConfirmed then
            replica:FireServer("Restart")
            Actions.ToggleMenu("Settings", false)
        end
        return isConfirmed
    end)
    scope:BindAction("GameReturnLobby", function(skipPrompt: true?)
        local isConfirmed = promptReturnToLobbyConfirmation()
        if isConfirmed then
            replica:FireServer("Lobby")
            Actions.ToggleMenu("Settings", false)
        end
        return isConfirmed
    end)

    -- Cleanup
    replica.Maid:Add(function()
        scope:doCleanup()
        gameReplica = nil
    end)
    replica.Maid:Add(Nodes.GET_GAME_REPLICA:Connect(function()
        return replica
    end))

    Nodes.GAME_REPLICA_LOADED:FireSelf(replica)
end)

ReplicaClient.OnNew("GamePlayerData", function(replica: ReplicaClient.Replica)
    gamePlayerReplica = replica
    ClientData.GamePlayer:Set(replica)

    ImportBatcher.TrackRootReplica(replica, {
        Interval = 1 / 10,
        MaxStateDepth = 1,
        Label = "GamePlayerState",
        IgnoreRootKeys = { SessionRewards = true },

        Set = Dependencies.SetGamePlayerState,
        SetPath = Dependencies.SetGamePlayerStatePath
    })

    replica.Maid:Add(function()
        if gamePlayerReplica == replica then
            gamePlayerReplica = nil
        end
    end)
end)

ReplicaClient.OnNew("GameModifiers", function(replica: ReplicaClient.Replica)
    ClientData.GameModifiers:Set(replica)
    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(replica, Dependencies.GameModifiers))
end)

Nodes.GET_GAME_PLAYER_REPLICA:Connect(function()
    return gamePlayerReplica
end)

Nodes.IS_IN_GAME:Connect(function()
    return gameReplica ~= nil
end)
