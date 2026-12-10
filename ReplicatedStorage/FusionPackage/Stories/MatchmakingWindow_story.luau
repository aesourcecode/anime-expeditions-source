local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    MatchmakingWindow = require(Package.Components.Notifications.MatchmakingWindow),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)
local localPlayer = Players.LocalPlayer

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.PartyData = scope:Value()

    scope:BindAction("PartySetQueueData", function(queueData)
        local data = peek(Dependencies.PartyData) or {}
        data.QueueData = queueData
        data.Players = { localPlayer, localPlayer, localPlayer, localPlayer, localPlayer, localPlayer, localPlayer }
        data.MaxPlayers = 4
        data.Leader = localPlayer
        Dependencies.PartyData:set(data)
    end)

    Actions.PartySetQueueData({
        Gamemode = "Story",
        MapName = "Dressrosa",
        ActName = "Act 1",
        Difficulty = "Normal"
    })

    scope:MatchmakingWindow({
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
