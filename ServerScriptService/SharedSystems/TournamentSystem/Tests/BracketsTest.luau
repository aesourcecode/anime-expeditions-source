local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local TestRunner = require(script.Parent.TestRunner)

local BracketsTest = {}

-- Unique per run: counters persist in the real DataStore (flushed on Destroy/close), so a
-- fixed key would accumulate totals across Studio runs and double the counts
local RUN_KEY = `BT{HttpService:GenerateGUID(false):sub(1, 8)}`

local function newMockParams(id: string, maxBrackets: number)
    local params = { Id = id, MaxBrackets = maxBrackets }

    function params:GetCurrentSeason(): number
        return 1
    end

    function params:GetDataKey(): string
        return RUN_KEY
    end

    return params
end

local function sumCounts(counts: { [string]: number }): number
    local total = 0
    for _, count in counts do
        total += count
    end
    return total
end

local function isEnvironmentStorageError(err: any): boolean
    local text = tostring(err)
    return text:find("must publish") ~= nil
end

function BracketsTest.Run()
    local Root = ServerScriptService.SharedSystems.TournamentSystem

    local BaseBrackets = TestRunner.RequireOrSkip("Brackets", function()
        return require(Root.TournamentClass.BaseBrackets)
    end)

    if not BaseBrackets then
        return
    end

    TestRunner.Suite("Brackets.InMemoryCorrectness", function(suite)
        local brackets = BaseBrackets.new(newMockParams("BracketsTestA", 3))

        suite.Test("GetRandomBracket + IncrementCounter conserves the total across 240 assignments", function()
            for _ = 1, 240 do
                local bracketName = brackets:GetRandomBracket()
                brackets:IncrementCounter(bracketName)
            end

            local total = sumCounts(brackets:GetTeamCounts())
            TestRunner.AssertEqual(total, 240, "no increment should be lost purely from queueing")
        end)

        suite.Test("DecrementCounter reduces the live total immediately, before any flush", function()
            brackets:DecrementCounter("1")
            local total = sumCounts(brackets:GetTeamCounts())
            TestRunner.AssertEqual(total, 239, "a queued decrement must be visible in GetTeamCounts right away")
        end)

        suite.Test("a bracket at the team cap is excluded from GetOpenBrackets", function()
            local saturated = BaseBrackets.new(newMockParams("BracketsTestCap", 3))

            for _ = 1, 100 do
                saturated:IncrementCounter("1")
            end

            local counts = saturated:GetTeamCounts()
            TestRunner.AssertEqual(counts["1"], 100, "bracket 1 should show exactly 100 after 100 increments")

            local open = saturated:GetOpenBrackets()
            TestRunner.AssertTrue(not table.find(open, 1), "bracket 1 must not be offered once it holds 100 teams")
            TestRunner.AssertEqual(#open, 3, "should still offer 3 open brackets by growing past the saturated one")

            saturated:Destroy()
        end)

        brackets:Destroy()
    end)

    TestRunner.Suite("Brackets.Persistence", function(suite)
        local brackets = BaseBrackets.new(newMockParams("BracketsTestPersist", 3))

        suite.Test("SnapshotToData round-trips through the real DataStore key", function()
            brackets:IncrementCounter("1")
            brackets:IncrementCounter("1")
            brackets:IncrementCounter("2")

            brackets:SnapshotToData()

            local datastore = brackets:GetCounterDatastore()
            local ok, saved = pcall(function()
                return datastore:GetAsync(brackets:GetBracketStoreName())
            end)

            if not ok and isEnvironmentStorageError(saved) then
                TestRunner.Skip(
                    "Brackets.Persistence",
                    "SnapshotToData round-trips through the real DataStore key",
                    `DataStoreService unavailable in this place: {saved}`
                )
                return
            end

            TestRunner.AssertTrue(ok, `expected a successful GetAsync, got: {tostring(saved)}`)
            TestRunner.AssertEqual(tonumber(saved["1"]) or 0, 2, "bracket 1 should have persisted with count 2")
            TestRunner.AssertEqual(tonumber(saved["2"]) or 0, 1, "bracket 2 should have persisted with count 1")
        end)

        brackets:Destroy()
    end)

    TestRunner.Suite("Brackets.ResetSafety", function(suite)
        suite.Test("Reset() preserves pending deltas for the next flush instead of dropping them", function()
            local brackets = BaseBrackets.new(newMockParams("BracketsTestReset", 3))

            brackets:IncrementCounter("1")
            brackets:IncrementCounter("1")
            brackets:Reset()

            -- Reset intentionally does NOT flush (a synchronized flush on season rollover
            -- caused cluster-wide KeyThrottled); the deltas stay queued for the jittered
            -- periodic loop. Force one pass now to verify nothing was dropped:
            brackets:FlushPendingDeltas()

            local datastore = brackets:GetCounterDatastore()
            local ok, saved = pcall(function()
                return datastore:GetAsync(brackets:GetBracketStoreName())
            end)

            if not ok and isEnvironmentStorageError(saved) then
                TestRunner.Skip(
                    "Brackets.ResetSafety",
                    "Reset() preserves pending deltas for the next flush instead of dropping them",
                    `DataStoreService unavailable in this place: {saved}`
                )
                return
            end

            TestRunner.AssertTrue(ok, `expected a successful GetAsync, got: {tostring(saved)}`)
            TestRunner.AssertEqual(
                tonumber(saved["1"]) or 0,
                2,
                "the 2 increments queued right before Reset must survive and flush, not be lost"
            )

            brackets:Destroy()
        end)
    end)
end

return BracketsTest
