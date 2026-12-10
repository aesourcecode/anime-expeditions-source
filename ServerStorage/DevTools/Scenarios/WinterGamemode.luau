-- Studio entry points through the normal match-start request. No saved-data helpers.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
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
    return player
end

local function getGame(player)
    player = getPlayer(player)
    local current = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    assert(current and current:GetGamemode() == "WinterGamemode", "Start Winter first")
    return current
end

function Scenario.Start(player)
    player = getPlayer(player)
    local current = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    assert(not current or not current:IsActive(), "Leave the current match before starting Winter")
    Nodes.START_GAME:FireSelf({
        Players = { player },
        Leader = player,
        QueueData = {
            Gamemode = "WinterGamemode",
            MapName = "WinterGamemode",
            Difficulty = "Normal",
            HostUserId = player.UserId
        }
    })
    return "Winter requested; accept the match start vote when it appears."
end

-- Skips straight to the finale
function Scenario.ReleaseCaptain(player)
    local current = getGame(player)
    assert(current.Captives, "The match hasn't started yet")
    current.Captives:ReleaseCaptain()
    return "Captain released."
end

function Scenario.GiveCinders(amount, player)
    local current = getGame(player)
    assert(current.Cinders, "The match hasn't started yet")
    current.Cinders:GiveAll(amount or 1000)
    local target = if current.Cinders.IsShared then "the team pool" else "everyone"
    return `Gave {amount or 1000} Cinders to {target}.`
end

function Scenario.FillLanterns(player)
    local current = getGame(player)
    assert(current.Lanterns, "No lanterns (missing from the map, or the match hasn't started)")
    for _, lantern in current.Lanterns.Lanterns do
        lantern.Fuel = lantern.Config.MaxFuel
    end
    current.Lanterns:Update(0)
    current.Lanterns:Replicate()
    return `Filled {#current.Lanterns.Lanterns} lanterns.`
end

-- The next contribution starts the vote
function Scenario.PrimeShrine(player)
    local current = getGame(player)
    assert(current.Shrine, "The match hasn't started yet")
    current.Shrine.Cinders = current.Shrine.Config.Required - 1
    current.Shrine:Refresh()
    return "Shrine is one Cinder short."
end

function Scenario.NextBlizzardPhase(player)
    local current = getGame(player)
    assert(current.Blizzard, "No blizzard (disabled, or the match hasn't started)")
    current.Blizzard.PhaseEndsAt = 0
    return "Blizzard phase skipped."
end

return Scenario
