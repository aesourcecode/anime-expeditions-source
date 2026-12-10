local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    JoinParty = require(Package.Components.Prompts.JoinParty),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)
local localPlayer = Players.LocalPlayer

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)

    Dependencies.PublicParties = {}

    playerData.CompletedMaps = {
        Story = {
            SchoolGrounds = {
                ["Act 1"] = {
                    Normal = {
                        ClearCount = 1,
                        FastestTime = 100
                    }
                }
            }
        }
    }

    for index = 1, 10 do
        Dependencies.PublicParties[tostring(index)] = {
            QueueData = {
                Gamemode = "Story",
                MapName = "Dressrosa",
                ActName = "Act 1",
                Difficulty = "Normal"
            },
            MaxPlayers = 4
        }
    end

    scope:JoinParty({})

    scope:BindAction("PartySetQueueData", function(queueData)
        local data = peek(Dependencies.PartyData) or {}
        data.QueueData = queueData
        data.Players = { localPlayer, localPlayer, localPlayer, localPlayer, localPlayer, localPlayer, localPlayer }
        data.MaxPlayers = 4
        data.Leader = localPlayer
        Dependencies.PartyData:set(data)
    end)

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
