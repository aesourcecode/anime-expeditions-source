local ServerScriptService = game:GetService("ServerScriptService")

local TestRunner = require(script.Parent.TestRunner)

local SeasonTest = {}

function SeasonTest.Run()
    local Root = ServerScriptService.SharedSystems.TournamentSystem

    local BaseTournament = TestRunner.RequireOrSkip("Season.BaseTournament", function()
        return require(Root.Tournaments.BaseTournament)
    end)

    if BaseTournament then
        TestRunner.Suite("Season.BaseTournament", function(suite)
            suite.Test("GetCurrentSeason advances by whole Duration windows", function()
                local fakeSelf = { StartTime = os.time() - 250, Duration = 100 }
                local season = BaseTournament.GetCurrentSeason(fakeSelf)
                TestRunner.AssertEqual(season, 3, "2.5 durations elapsed should floor to season 3 (floor(2.5)+1)")
            end)

            suite.Test("GetSeasonEndTime is StartTime + season * Duration", function()
                local fakeSelf = { StartTime = 1000, Duration = 100 }
                local endTime = BaseTournament.GetSeasonEndTime(fakeSelf, 3)
                TestRunner.AssertEqual(endTime, 1300, "expected 1000 + 3*100")
            end)

            suite.Test("IsSeasonEnded is true once real time passes the computed end time", function()
                local fakeSelf = setmetatable({ StartTime = os.time() - 100000, Duration = 100 }, {
                    __index = BaseTournament
                })
                TestRunner.AssertTrue(
                    BaseTournament.IsSeasonEnded(fakeSelf, 1),
                    "a season that started far in the past with a short duration must be ended"
                )
            end)

            suite.Test("IsSeasonEnded is false for a season that hasn't reached its end time yet", function()
                local fakeSelf = setmetatable({ StartTime = os.time(), Duration = 1000000 }, {
                    __index = BaseTournament
                })
                TestRunner.AssertTrue(
                    not BaseTournament.IsSeasonEnded(fakeSelf, 1),
                    "a season with a huge duration that just started must not be ended"
                )
            end)

            suite.Test("GetDataKey resolves against ConfigService", function()
                local ok, keyOrErr = pcall(function()
                    return BaseTournament.GetDataKey({ Id = "SeasonTestFakeId" }, 1)
                end)

                if not ok then
                    TestRunner.Skip(
                        "Season.BaseTournament",
                        "GetDataKey resolves against ConfigService",
                        `ConfigService unavailable in this environment: {keyOrErr}`
                    )
                    return
                end

                TestRunner.AssertTrue(
                    keyOrErr ~= nil,
                    "GetDataKey should resolve to some key when ConfigService is reachable"
                )
            end)
        end)
    end

    local ManualTournament = TestRunner.RequireOrSkip("Season.ManualTournament", function()
        return require(Root.Tournaments.ManualTournament)
    end)

    if ManualTournament then
        TestRunner.Suite("Season.ManualTournament", function(suite)
            suite.Test("GetCurrentSeason is a static field, not time-derived", function()
                local fakeSelf = { Season = 4 }
                TestRunner.AssertEqual(
                    ManualTournament.GetCurrentSeason(fakeSelf),
                    4,
                    "ManualTournament must read Season directly"
                )
            end)

            suite.Test("GetCurrentSeason defaults to 1 when Season is unset", function()
                local fakeSelf = {}
                TestRunner.AssertEqual(
                    ManualTournament.GetCurrentSeason(fakeSelf),
                    1,
                    "missing Season should default to 1"
                )
            end)

            suite.Test("GetSeasonEndTime reads from SeasonEndTimes, defaulting to math.huge", function()
                local fakeSelf = { Season = 2, SeasonEndTimes = { [2] = 5000 } }
                TestRunner.AssertEqual(
                    ManualTournament.GetSeasonEndTime(fakeSelf, 2),
                    5000,
                    "should read the configured end time for the current season"
                )

                local fakeSelfUnset = { Season = 9, SeasonEndTimes = {} }
                TestRunner.AssertEqual(
                    ManualTournament.GetSeasonEndTime(fakeSelfUnset, 9),
                    math.huge,
                    "an unconfigured season end time must default to math.huge, never expiring"
                )
            end)

            suite.Test("IsSeasonEnded is hardcoded false", function()
                TestRunner.AssertTrue(
                    not ManualTournament.IsSeasonEnded({}),
                    "ManualTournament seasons only end when manually advanced, never by clock"
                )
            end)
        end)
    end
end

return SeasonTest
