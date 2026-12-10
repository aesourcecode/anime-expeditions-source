local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require("./ui-labs")
local Utils = require(Package.Utils)
local peek = Fusion.peek
local scoped = Fusion.scoped
local localPlayer = Players.LocalPlayer

local Components = {
    PartyView = require(Package.Components.Menu.PartyView),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local gamemodes = Utils.Table.Keys(Dependencies.Information.Gamemodes)
table.sort(gamemodes)
table.insert(gamemodes, 1, "None")

local story = {}
story.fusion = Fusion

story.controls = {
    Gamemode = UILabs.Choose(gamemodes)
}

story.story = function(props)
    local scope = scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    -- local queueData = { Gamemode = "Story", MapName = "SchoolGrounds", ActName = "Act
    -- 3", Difficulty = "Normal", }
    playerData.CompletedMaps = {
        Story = {
            SchoolGrounds = {
                ["Act 1"] = {
                    Normal = {
                        ClearCount = 1,
                        FastestTime = 100
                    }
                },
                ["Act 2"] = {
                    Normal = {
                        ClearCount = 1,
                        FastestTime = 100
                    }
                }
            }
        }
    }
    playerData.Level = 100

    -- local guideActName = Dependencies.Information.Maps:GetClosestAllowedActName(
    -- playerData.CompletedMaps, queueData.Gamemode, queueData.MapName, queueData.ActName,
    -- queueData.Difficulty ) queueData.ActName = guideActName

    Dependencies.PartyData = scope:Value()
    -- Dependencies.GameState = { Active = false, Parameters = { Gamemode = "Story",
    -- MapName = "Dressrosa", ActName = "Act 1", Difficulty = "Normal", }, }

    -- Shared.UINavigation:set("EnterGamemode")

    local gamemode = scope:GetState("ViewingGamemode")
    scope:Observer(props.controls.Gamemode):onBind(function()
        local newGamemode = peek(props.controls.Gamemode)
        if newGamemode == "None" then
            newGamemode = nil
        end
        gamemode:set(newGamemode)
    end)

    scope:PartyView({
        -- QueueData = queueData,
        Page = "Banner"
    })

    scope:BindAction("PartySetQueueData", function(queueData)
        local data = peek(Dependencies.PartyData) or {}
        data.QueueData = queueData
        data.Players = {
            localPlayer,
            Players:GetPlayers()[1],
            Players:GetPlayers()[2],
            Players:GetPlayers()[3],
            localPlayer,
            localPlayer,
            localPlayer
        }
        data.MaxPlayers = 9
        data.Leader = localPlayer
        Dependencies.PartyData:set(data)
    end)

    -- Actions.PartySetQueueData({ Gamemode = "VillainInvasion", MapName =
    -- "VillainInvasion", ActName = "Act 1", Difficulty = "Normal", })

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end

return story
