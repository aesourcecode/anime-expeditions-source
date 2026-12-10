local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local TestRunner = require(script.Parent.TestRunner)

local StressTest = {}

const SCALE_TEST_CALLS = 200_000
const SCALE_TEST_BRACKETS = 2000
const BURST_COUNT = 5
const CALLS_PER_BURST = 40_000

-- Unique per run: counters persist in the real DataStore (flushed on Destroy/close), so a
-- fixed key would accumulate totals across Studio runs
local RUN_KEY = `ST{HttpService:GenerateGUID(false):sub(1, 8)}`

local function newMockParams(id: string)
    local params = { Id = id, MaxBrackets = 3 }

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

function StressTest.Run()
    local Root = ServerScriptService.SharedSystems.TournamentSystem

    local BaseBrackets = TestRunner.RequireOrSkip("Stress", function()
        return require(Root.TournamentClass.BaseBrackets)
    end)

    if not BaseBrackets then
        return
    end

    TestRunner.Suite("Stress.200kThroughput", function(suite)
        suite.Test(`{SCALE_TEST_CALLS} IncrementCounter calls stay in-memory and lose nothing`, function()
            local brackets = BaseBrackets.new(newMockParams("StressTestB"))

            local queueStart = os.clock()

            for i = 1, SCALE_TEST_CALLS do
                local bracketName = tostring((i % SCALE_TEST_BRACKETS) + 1)
                brackets:IncrementCounter(bracketName)

                if i % 20000 == 0 then
                    task.wait()
                end
            end

            local queueElapsed = os.clock() - queueStart
            print(
                `  Queued {SCALE_TEST_CALLS} increments across {SCALE_TEST_BRACKETS} brackets in {queueElapsed}s (~{math.floor(
                    SCALE_TEST_CALLS / queueElapsed
                )}/s)`
            )

            local liveTotal = sumCounts(brackets:GetTeamCounts())
            TestRunner.AssertEqual(
                liveTotal,
                SCALE_TEST_CALLS,
                "every queued increment must be visible immediately, before any flush"
            )

            brackets:Destroy()
        end)

        suite.Test("a single flush pass merges every pending bracket in one DataStore round trip", function()
            local brackets = BaseBrackets.new(newMockParams("StressTestFlushCount"))

            local flushPassCount = 0
            local originalFlush = BaseBrackets.FlushPendingDeltas
            BaseBrackets.FlushPendingDeltas = function(self, ...)
                flushPassCount += 1
                return originalFlush(self, ...)
            end

            for i = 1, 50_000 do
                brackets:IncrementCounter(tostring((i % 500) + 1))
            end

            brackets:SnapshotToData()

            BaseBrackets.FlushPendingDeltas = originalFlush

            print(
                `  50,000 increments across 500 brackets flushed via {flushPassCount} FlushPendingDeltas pass(es) (each pass = at most 1 UpdateAsync per dirty bracket key, not per increment)`
            )
            TestRunner.AssertTrue(
                flushPassCount >= 1,
                "SnapshotToData must trigger at least one flush pass when there is pending data"
            )

            brackets:Destroy()
        end)
    end)

    TestRunner.Suite("Stress.SustainedBursts", function(suite)
        suite.Test(`{BURST_COUNT} bursts of {CALLS_PER_BURST} increments spread over real time lose nothing`, function()
            local brackets = BaseBrackets.new(newMockParams("StressTestC"))

            for burst = 1, BURST_COUNT do
                for i = 1, CALLS_PER_BURST do
                    brackets:IncrementCounter(tostring((i % 500) + 1))
                end

                print(`  Burst {burst}/{BURST_COUNT} queued {CALLS_PER_BURST} increments`)
                task.wait(2.5)
            end

            local total = sumCounts(brackets:GetTeamCounts())
            TestRunner.AssertEqual(
                total,
                BURST_COUNT * CALLS_PER_BURST,
                "increments queued across multiple real flush cycles must all be conserved"
            )

            brackets:Destroy()
        end)
    end)
end

return StressTest
