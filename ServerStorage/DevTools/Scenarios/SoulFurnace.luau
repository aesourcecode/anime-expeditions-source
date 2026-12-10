-- Studio entry points through the normal match-start request. No saved-data helpers.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Nodes = require(ReplicatedStorage.Nodes)
local State = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.SoulFurnace.State)
local Scenario = {}

local function getPlayer(player)
    assert(
        RunService:IsStudio() and RunService:IsServer() and RunService:IsRunning(),
        "Use the Studio server command bar during Play"
    )
    assert(game.PlaceId == 130969270913495, "This launcher is for Anime Expeditions Testing")
    if not player then
        local participants = Players:GetPlayers()
        assert(#participants == 1, "Pass the player explicitly when testing with multiple players")
        player = participants[1]
    end
    assert(
        typeof(player) == "Instance" and player:IsA("Player") and player.Parent == Players,
        "Player is not in this session"
    )
    return player
end

local function getGame(player)
    player = getPlayer(player)
    local current = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    assert(current and current:GetGamemode() == "SoulFurnace", "Start Soul Furnace first")
    return current, player
end

function Scenario.Start(player)
    player = getPlayer(player)
    local map = ServerStorage.Assets.Maps:FindFirstChild("SoulFurnace")
    assert(map and map:FindFirstChild("Paths"), "Import and register the Soul Furnace map first")
    local current = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    assert(not current or not current:IsActive(), "Leave the current match before starting Soul Furnace")
    Nodes.START_GAME:FireSelf({
        Players = { player },
        Leader = player,
        QueueData = {
            Gamemode = "SoulFurnace",
            MapName = "SoulFurnace",
            Difficulty = "Hard",
            HostUserId = player.UserId
        }
    })
    return "Soul Furnace requested; accept the match start vote when it appears."
end

function Scenario.Snapshot(player)
    local current, participant = getGame(player)
    local state = current.SoulFurnaceState
    assert(state, "The match is still initializing")
    local snapshot = State.GetSnapshot(state)
    snapshot.Wave = current:GetWave()
    snapshot.GameTime = current.TimeManager.Time
    snapshot.DisabledPaths = table.clone((current.MapClass :: { GetDisabledPaths: (unknown) -> {} }):GetDisabledPaths())
    local wallet = state.Wallets[tostring(participant.UserId)]
    snapshot.Souls = wallet and wallet.Souls or 0
    snapshot.PendingCandy = State.GetCandyReward(state, tostring(participant.UserId))
    local job = state.Jobs[tostring(participant.UserId)]
    snapshot.Forge = if job then table.clone(job) else nil
    return snapshot
end

function Scenario.FillHeatBar(player)
    local current, participant = getGame(player)
    assert(current:IsActive(), "Start the wave vote first")
    local state = current.SoulFurnaceState
    current:AddSoulFurnaceSouls(State.GetHeatRequirement(state) - state.HeatSouls)
    current:ReplicateSoulFurnace()
    return Scenario.Snapshot(participant)
end

function Scenario.Forge(recipeId, player)
    local current, participant = getGame(player)
    return current:Request_SoulFurnaceForge(participant, recipeId)
end

return Scenario
