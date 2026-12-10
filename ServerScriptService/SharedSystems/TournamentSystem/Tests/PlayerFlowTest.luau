local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local TestRunner = require(script.Parent.TestRunner)

local PlayerFlowTest = {}

function PlayerFlowTest.Run()
    local player = Players:GetPlayers()[1]

    if not player then
        TestRunner.Skip(
            "PlayerFlow",
            "team invite / finalize / forfeit / claim reward",
            "needs at least one connected Player in the session (this suite is not runnable from the Edit-mode command bar, and multi-player flows need 2+ real clients - covered mentally by code review instead)"
        )
        return
    end

    local PlayerClasses = TestRunner.RequireOrSkip("PlayerFlow", function()
        return require(ServerStorage.Modules.PlayerClasses)
    end)

    if not PlayerClasses then
        return
    end

    local playerClass = PlayerClasses[player]
    if not playerClass then
        TestRunner.Skip(
            "PlayerFlow",
            "team invite / finalize / forfeit / claim reward",
            `PlayerClasses[{player.Name}] has not loaded (likely because ProfileStore/DataStore is unavailable in this place)`
        )
        return
    end

    local Root = ServerScriptService.SharedSystems.TournamentSystem
    local TournamentClass = TestRunner.RequireOrSkip("PlayerFlow", function()
        return require(Root.TournamentClass)
    end)

    if not TournamentClass then
        return
    end

    TestRunner.Suite("PlayerFlow.ReadOnly", function(suite)
        suite.Test("GetPlayerPlacement on a tournament with no data returns Unranked, not an error", function()
            local fakeParams = {
                GetCurrentSeason = function()
                    return 1
                end,
                GetPlayerTournamentData = function()
                    return nil
                end
            }
            local fakeSelf = setmetatable({ Parameters = fakeParams }, { __index = TournamentClass })

            local placement = TournamentClass.GetPlayerPlacement(fakeSelf, player, 1)
            TestRunner.AssertEqual(
                placement,
                "Unranked",
                "a player with no bracket data for a season must read back as Unranked"
            )
        end)
    end)

    TestRunner.Skip(
        "PlayerFlow",
        "InvitePlayerToTeam / AcceptPlayerInvite / KickPlayerFromTeam / FinalizeTeam / ForfeitTeam",
        "these need 2+ distinct real Players in the same server to exercise team formation meaningfully - not simulated here to avoid faking Player objects (Player is an engine-only, non-constructible instance); verified by manual code review instead, see chat notes"
    )
end

return PlayerFlowTest
