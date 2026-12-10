local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local TestRunner = require(script.Parent.TestRunner)

local LeaderboardTest = {}

-- Unique per run: bracket counters persist in the real DataStore (flushed on
-- Destroy/close), so a fixed key would accumulate team counts across Studio runs
local RUN_KEY = `LT{HttpService:GenerateGUID(false):sub(1, 8)}`

local function newMockParams(id: string)
    local params = { Id = id }

    function params:GetCurrentSeason(): number
        return 1
    end

    function params:GetDataKey(): string
        return RUN_KEY
    end

    function params:GetDataStoreName(season: number, bracketName: string, dataKey: string?): string
        return `LeaderboardTest_{dataKey or RUN_KEY}_{season}_{bracketName}`
    end

    return params
end

local function stubCommunicator()
    return {
        ExecuteOncePerServer = function(_self, _key, callback, ...)
            callback(...)
            return true
        end
    }
end

function LeaderboardTest.Run()
    local Root = ServerScriptService.SharedSystems.TournamentSystem

    local BaseLeaderboard = TestRunner.RequireOrSkip("Leaderboard", function()
        return require(Root.TournamentClass.BaseLeaderboard)
    end)
    local BaseBrackets = TestRunner.RequireOrSkip("Leaderboard", function()
        return require(Root.TournamentClass.BaseBrackets)
    end)
    local BaseDatastore = TestRunner.RequireOrSkip("Leaderboard", function()
        return require(Root.TournamentClass.BaseDatastore)
    end)

    if not (BaseLeaderboard and BaseBrackets and BaseDatastore) then
        return
    end

    TestRunner.Suite("Leaderboard.PlacementMath", function(suite)
        suite.Test(
            "GetTeamPlacementInfo computes global rank, bracket rank and percentile from a pre-seeded cache, with no network calls",
            function()
                local params = newMockParams("LeaderboardTestPlacement")
                local brackets = BaseBrackets.new(params)
                local datastore = BaseDatastore.new(params)
                local leaderboard = BaseLeaderboard.new(params, datastore, brackets, stubCommunicator())

                brackets:IncrementCounter("1")
                brackets:IncrementCounter("1")
                brackets:IncrementCounter("1")

                local rankedEntries = {
                    { key = "teamA", value = 500 },
                    { key = "teamB", value = 300 },
                    { key = "teamC", value = 100 }
                }

                leaderboard.CachedLeaderboards["1"] = {
                    ["1"] = { Data = rankedEntries, LastUpdateTime = os.time() },
                    ["_GLOBAL"] = { Data = rankedEntries, LastUpdateTime = os.time() }
                }

                local globalRank, bracketRank, percentile, teamCount =
                    leaderboard:GetTeamPlacementInfo(1, "1", "teamB", RUN_KEY)

                TestRunner.AssertEqual(
                    teamCount,
                    3,
                    "the bracket should show 3 teams, matching the 3 IncrementCounter calls"
                )
                TestRunner.AssertEqual(bracketRank, 2, "teamB should rank 2nd within its bracket")
                TestRunner.AssertEqual(globalRank, 2, "teamB should also rank 2nd globally in this seeded data")
                TestRunner.AssertTrue(
                    math.abs(percentile - ((3 - 2 + 1) / 3) * 100) < 0.001,
                    "percentile should be (teamCount-rank+1)/teamCount * 100"
                )

                brackets:Destroy()
                datastore:Destroy()
                leaderboard:Destroy()
            end
        )

        suite.Test("GetTeamPlacementInfo reports zero teams and no placement for an empty bracket", function()
            local params = newMockParams("LeaderboardTestEmpty")
            local brackets = BaseBrackets.new(params)
            local datastore = BaseDatastore.new(params)
            local leaderboard = BaseLeaderboard.new(params, datastore, brackets, stubCommunicator())

            local globalRank, bracketRank, percentile, teamCount =
                leaderboard:GetTeamPlacementInfo(1, "1", "nobody", RUN_KEY)

            TestRunner.AssertEqual(teamCount, 0, "a bracket nobody has joined should show 0 teams")
            TestRunner.AssertTrue(
                globalRank == nil and bracketRank == nil and percentile == nil,
                "there is no placement to report when the bracket is empty"
            )

            brackets:Destroy()
            datastore:Destroy()
            leaderboard:Destroy()
        end)

        suite.Test("GetTeamPlacementInBracket and GetTeamGlobalPlacement agree with GetTeamPlacementInfo", function()
            local params = newMockParams("LeaderboardTestAgree")
            local brackets = BaseBrackets.new(params)
            local datastore = BaseDatastore.new(params)
            local leaderboard = BaseLeaderboard.new(params, datastore, brackets, stubCommunicator())

            brackets:IncrementCounter("1")
            brackets:IncrementCounter("1")

            local rankedEntries = {
                { key = "teamA", value = 10 },
                { key = "teamB", value = 5 }
            }

            leaderboard.CachedLeaderboards["1"] = {
                ["1"] = { Data = rankedEntries, LastUpdateTime = os.time() },
                ["_GLOBAL"] = { Data = rankedEntries, LastUpdateTime = os.time() }
            }

            local bracketRank = leaderboard:GetTeamPlacementInBracket(1, "1", "teamA", RUN_KEY)
            local globalRank = leaderboard:GetTeamGlobalPlacement(1, "teamA", RUN_KEY)
            local _, infoRank = leaderboard:GetTeamPlacementInfo(1, "1", "teamA", RUN_KEY)

            TestRunner.AssertEqual(bracketRank, 1, "teamA should be rank 1 in its bracket")
            TestRunner.AssertEqual(globalRank, 1, "teamA should be rank 1 globally")
            TestRunner.AssertEqual(
                infoRank,
                bracketRank,
                "GetTeamPlacementInfo's bracket rank must match GetTeamPlacementInBracket directly"
            )

            brackets:Destroy()
            datastore:Destroy()
            leaderboard:Destroy()
        end)
    end)
end

return LeaderboardTest
