local ServerScriptService = game:GetService("ServerScriptService")

local TestRunner = require(script.Parent.TestRunner)

local TeamKeyTest = {}

function TeamKeyTest.Run()
    local Root = ServerScriptService.SharedSystems.TournamentSystem

    local TournamentClass = TestRunner.RequireOrSkip("TeamKey", function()
        return require(Root.TournamentClass)
    end)

    if not TournamentClass then
        return
    end

    TestRunner.Suite("TeamKey", function(suite)
        suite.Test("GenerateTeamKey joins user ids in the order given, unsorted", function()
            local key = TournamentClass.GenerateTeamKey(nil, { 3, 1, 2 })
            TestRunner.AssertEqual(key, "3,1,2", "GenerateTeamKey must not sort - only GenerateTeamKeyPlayers does")
        end)

        suite.Test("GetTeamUserIds parses a well-formed key back into numbers", function()
            local userIds = TournamentClass.GetTeamUserIds(nil, "3,1,2")
            TestRunner.AssertEqual(#userIds, 3, "expected 3 user ids")
            TestRunner.AssertEqual(userIds[1], 3, "first id should be 3")
            TestRunner.AssertEqual(userIds[2], 1, "second id should be 1")
            TestRunner.AssertEqual(userIds[3], 2, "third id should be 2")
        end)

        suite.Test("round-trips through GenerateTeamKey -> GetTeamUserIds -> GenerateTeamKey", function()
            local original = { 501, 42, 9001 }
            local key = TournamentClass.GenerateTeamKey(nil, original)
            local parsedIds = TournamentClass.GetTeamUserIds(nil, key)
            local roundTrippedKey = TournamentClass.GenerateTeamKey(nil, parsedIds)

            TestRunner.AssertEqual(
                roundTrippedKey,
                key,
                "encoding the parsed ids again must reproduce the exact same key"
            )
        end)

        suite.Test("GetTeamUserIds silently drops non-numeric segments instead of erroring", function()
            local userIds = TournamentClass.GetTeamUserIds(nil, "3,abc,2")
            TestRunner.AssertEqual(#userIds, 2, "the malformed segment should be dropped, not crash the parse")
            TestRunner.AssertEqual(userIds[1], 3, "first valid id should survive")
            TestRunner.AssertEqual(userIds[2], 2, "second valid id should survive")
        end)

        suite.Test("GetTeamUserIds on an empty string yields an empty list, not an error", function()
            local userIds = TournamentClass.GetTeamUserIds(nil, "")
            TestRunner.AssertEqual(#userIds, 0, "empty key should parse to zero ids")
        end)
    end)
end

return TeamKeyTest
