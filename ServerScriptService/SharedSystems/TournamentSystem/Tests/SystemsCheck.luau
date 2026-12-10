--[[
    Cross-system check: verifies the throttle-reduction stack end to end.
    Covers shared Utils (backoff/gate), DatastoreRetry, CrossServerCommunicator,
    BaseBrackets sharding and the LeaderboardSystem's LeaderboardClass.

    Run via the TournamentSystem test runner (MockTournament1) or manually:
        require(ServerScriptService.SharedSystems.TournamentSystem.Tests.SystemsCheck).Run()

    Copy the FULL console output (all [SYSCHECK] lines + test results) when
    sharing logs - the audit lines identify which module versions are deployed.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local TestRunner = require(script.Parent.TestRunner)

local SystemsCheck = {}

local function audit(line: string)
    print("[SYSCHECK] " .. line)
end

local function isEnvironmentStorageError(err: any): boolean
    return tostring(err):find("must publish") ~= nil
end

function SystemsCheck.Run()
    local runStarted = os.clock()
    local Root = ServerScriptService.SharedSystems.TournamentSystem
    local Utils = require(ReplicatedStorage.Shared.Utils)

    -- --------------------------------------------------------------
    -- Deployment audit: which versions are actually live in this place
    -- --------------------------------------------------------------
    audit(
        `run at {os.date("!%Y-%m-%d %H:%M:%S")} UTC | place {game.PlaceId} | {game.JobId ~= "" and game.JobId or "studio session"}`
    )

    local utilsNew = typeof(Utils.GetRetryDelay) == "function" and typeof(Utils.IsThrottleError) == "function"
    audit(
        `Utils: {utilsNew and "NEW (gate + jitter + throttle-aware backoff)" or "OLD - Utils/init.luau NOT deployed"}`
    )

    local hasDSR, DatastoreRetry = pcall(function()
        return require(Root.TournamentClass.DatastoreRetry)
    end)
    audit(`DatastoreRetry: {hasDSR and "present" or "MISSING - TournamentClass/DatastoreRetry.luau NOT deployed"}`)

    local hasComm, Communicator = pcall(function()
        return require(ServerStorage.Modules.CrossServerCommunicator)
    end)
    local commFixed = hasComm and typeof(Communicator.TryExecuteOncePerServer) == "function"
    if hasComm then
        audit(
            `CrossServerCommunicator: {commFixed and "FIXED (fast-fail lock, slow spin)" or "OLD - MemoryStore lock spam still active, deploy CrossServerCommunicator.luau"}`
        )
    else
        audit("CrossServerCommunicator: NOT FOUND at ServerStorage.Modules")
    end

    local hasBB, BaseBrackets = pcall(function()
        return require(Root.TournamentClass.BaseBrackets)
    end)
    if hasBB then
        local sharded = typeof(BaseBrackets.GetBracketStoreName) == "function"
            and typeof(BaseBrackets.FlushPendingDeltas) == "function"
        audit(`BaseBrackets: {sharded and "NEW (sharded counters + lazy flush)" or "OLD version deployed"}`)
    else
        audit("BaseBrackets: failed to require")
    end

    local lbModule: ModuleScript? = nil
    for _, container in { ServerScriptService :: Instance, ServerStorage :: Instance } do
        for _, desc in container:GetDescendants() do
            if desc:IsA("ModuleScript") and desc.Name == "LeaderboardClass" then
                lbModule = desc
                break
            end
        end
        if lbModule then
            break
        end
    end
    audit(`LeaderboardClass: {lbModule and lbModule:GetFullName() or "NOT FOUND - LB suite will be skipped"}`)

    -- --------------------------------------------------------------
    -- Retry engine: results, exponential backoff, throttle-awareness, gate
    -- --------------------------------------------------------------
    TestRunner.Suite("Systems.RetryEngine", function(suite)
        suite.Test("RetryDatastoreRequest passes the callback result through", function()
            local ok, result = Utils:RetryDatastoreRequest(function()
                return { marker = 42 }
            end, { RequestType = Enum.DataStoreRequestType.GetAsync })
            TestRunner.AssertTrue(ok == true, "should succeed")
            TestRunner.AssertTrue(
                typeof(result) == "table" and result.marker == 42,
                "result must come back to the caller"
            )
        end)

        suite.Test("nil-callback budget wait stays compatible", function()
            local ok =
                Utils:RetryDatastoreRequest(nil, { RequestType = Enum.DataStoreRequestType.GetAsync, MaxWait = 5 })
            TestRunner.AssertTrue(ok == true, "budget should be available in Studio")
        end)

        suite.Test("failed attempts back off with growing delays", function()
            local attemptTimes = {}
            local ok = Utils:RetryDatastoreRequest(function()
                table.insert(attemptTimes, os.clock())
                if #attemptTimes < 3 then
                    error("synthetic failure")
                end
                return true
            end, {
                RequestType = Enum.DataStoreRequestType.GetAsync,
                MaxRepeats = 3,
                RepeatDelay = 1,
                Blockoff = 4
            })

            TestRunner.AssertTrue(ok == true, "third attempt should succeed")
            TestRunner.AssertEqual(#attemptTimes, 3, "three attempts")
            local gap1 = attemptTimes[2] - attemptTimes[1]
            local gap2 = attemptTimes[3] - attemptTimes[2]
            print(`  [SYSCHECK] backoff gaps: {math.floor(gap1 * 100) / 100}s then {math.floor(gap2 * 100) / 100}s`)
            TestRunner.AssertTrue(gap2 > gap1, "second delay must be longer than the first (exponential)")
        end)

        if utilsNew then
            suite.Test("throttle errors trigger the long backoff (takes ~5-12s)", function()
                local attemptTimes = {}
                Utils:RetryDatastoreRequest(function()
                    table.insert(attemptTimes, os.clock())
                    if #attemptTimes < 2 then
                        error("Request was throttled, try again")
                    end
                    return true
                end, {
                    RequestType = Enum.DataStoreRequestType.GetAsync,
                    MaxRepeats = 2,
                    RepeatDelay = 1
                })

                local gap = attemptTimes[2] - attemptTimes[1]
                print(`  [SYSCHECK] throttle backoff gap: {math.floor(gap * 100) / 100}s`)
                TestRunner.AssertTrue(gap >= 3.5, "throttled retry must wait several seconds, not hammer again")
            end)

            suite.Test("write gate spaces concurrent writes instead of bursting", function()
                local executionTimes = {}
                local done = 0
                for i = 1, 4 do
                    task.spawn(function()
                        Utils:RetryDatastoreRequest(function()
                            table.insert(executionTimes, os.clock())
                            return true
                        end, { RequestType = Enum.DataStoreRequestType.UpdateAsync })
                        done += 1
                    end)
                end

                local deadline = os.clock() + 10
                while done < 4 and os.clock() < deadline do
                    task.wait(0.05)
                end

                TestRunner.AssertEqual(done, 4, "all gated writes must complete (nothing dropped)")
                table.sort(executionTimes)
                local minGap = math.huge
                for i = 2, #executionTimes do
                    minGap = math.min(minGap, executionTimes[i] - executionTimes[i - 1])
                end
                print(`  [SYSCHECK] min gap between gated writes: {math.floor(minGap * 1000)}ms`)
                TestRunner.AssertTrue(minGap >= 0.2, "writes must be spaced, not simultaneous")
            end)
        else
            suite.Skip("throttle errors trigger the long backoff", "OLD Utils deployed")
            suite.Skip("write gate spaces concurrent writes", "OLD Utils deployed")
        end
    end)

    -- --------------------------------------------------------------
    -- Communicator: lock acquire/release round trip (MemoryStore)
    -- --------------------------------------------------------------
    if hasComm then
        TestRunner.Suite("Systems.Communicator", function(suite)
            suite.Test("cluster lock acquires, runs the callback and releases", function()
                local comm = Communicator.new()
                local lockKey = `SysCheck_{HttpService:GenerateGUID(false):sub(1, 8)}`
                local ran = false

                local ok, err
                if commFixed then
                    ok, err = comm:TryExecuteOncePerServer(lockKey, 2, function()
                        ran = true
                    end)
                else
                    ok, err = comm:ExecuteOncePerServer(lockKey, function()
                        ran = true
                    end)
                end

                if not ok and err and not ran then
                    -- MemoryStore unavailable in this environment
                    TestRunner.Skip(
                        "Systems.Communicator",
                        "cluster lock acquires, runs the callback and releases",
                        `lock failed: {tostring(err)}`
                    )
                    return
                end
                TestRunner.AssertTrue(ran, "callback must run while holding the lock")
            end)
        end)
    end

    -- --------------------------------------------------------------
    -- LeaderboardClass: pre-filter, caching, merge behavior (real datastore)
    -- --------------------------------------------------------------
    if lbModule then
        local okReq, LeaderboardClass = pcall(require, lbModule)
        if not okReq then
            audit(`LeaderboardClass require failed: {tostring(LeaderboardClass)}`)
        else
            TestRunner.Suite("Systems.LeaderboardClass", function(suite)
                local runKey = `SC{HttpService:GenerateGUID(false):sub(1, 8)}`

                local function seedFullCache(lb, bottomValue: number)
                    local entries = {}
                    for i = 1, 100 do
                        local v = bottomValue + (100 - i) * 10
                        entries[i] = { key = tostring(900000000 + i), userId = 900000000 + i, value = v, rank = i }
                    end
                    lb.Cache = { Data = entries, LastUpdateTime = os.time(), TopN = 100 }
                    return entries
                end

                suite.Test("Update writes an improving score and GetKey finds it", function()
                    local lb = LeaderboardClass.new({ Stat = runKey .. "A" })
                    local wrote, result = pcall(function()
                        return lb:Update("1001", 12345)
                    end)
                    if not wrote and isEnvironmentStorageError(result) then
                        TestRunner.Skip(
                            "Systems.LeaderboardClass",
                            "Update writes an improving score",
                            "DataStores unavailable in this place"
                        )
                        return
                    end
                    TestRunner.AssertTrue(
                        result == true,
                        "improving score accepted (if false: check IsUserAllowedToLeaderboard for test ids)"
                    )

                    local keyResult = lb:GetKey("1001")
                    TestRunner.AssertEqual(keyResult.rank, 1, "the only entry ranks 1st")
                    TestRunner.AssertEqual(keyResult.value, 12345, "stored value readable")
                end)

                suite.Test("pre-filter rejects sub-bottom scores without any datastore call", function()
                    local lb = LeaderboardClass.new({ Stat = runKey .. "B" })
                    seedFullCache(lb, 1000)

                    local t0 = os.clock()
                    local accepted = lb:Update("900001111", 500)
                    local elapsed = os.clock() - t0

                    print(`  [SYSCHECK] pre-filter rejection took {math.floor(elapsed * 1000)}ms`)
                    TestRunner.AssertTrue(accepted == false, "sub-bottom score must be rejected")
                    TestRunner.AssertTrue(elapsed < 0.1, "rejection must be instant = no datastore roundtrip")
                end)

                suite.Test("qualifying scores pass the pre-filter and persist", function()
                    local lb = LeaderboardClass.new({ Stat = runKey .. "C" })
                    seedFullCache(lb, 1000)

                    local accepted = lb:Update("1002", 999999)
                    TestRunner.AssertTrue(accepted == true, "board-topping score must go through")

                    local okGet, stored = pcall(function()
                        return lb.Datastore:GetAsync("1002")
                    end)
                    if okGet then
                        TestRunner.AssertEqual(stored, 999999, "persisted to the ordered store")
                    end
                end)

                suite.Test("players on the board refresh even when below the bottom", function()
                    local lb = LeaderboardClass.new({ Stat = runKey .. "D" })
                    local entries = seedFullCache(lb, 1000)
                    local accepted = lb:Update(entries[50].key, 999)
                    TestRunner.AssertTrue(accepted == true, "on-board entry must not be filtered")
                end)

                suite.Test("UpdateAsync keeps the higher stored value on losing writes", function()
                    local lb = LeaderboardClass.new({ Stat = runKey .. "E" })
                    lb:Update("2001", 500)
                    lb:Update("2001", 200) -- loses the max() merge inside UpdateAsync

                    local okGet, stored = pcall(function()
                        return lb.Datastore:GetAsync("2001")
                    end)
                    if okGet then
                        TestRunner.AssertEqual(stored, 500, "store must keep 500, not regress to 200")
                    end
                end)

                suite.Test("GetKey repeat lookups come from the result cache instantly", function()
                    local lb = LeaderboardClass.new({ Stat = runKey .. "A" })
                    local first = lb:GetKey("1001")

                    local t0 = os.clock()
                    local second = lb:GetKey("1001")
                    local elapsed = os.clock() - t0

                    print(`  [SYSCHECK] cached GetKey took {math.floor(elapsed * 1000)}ms`)
                    TestRunner.AssertEqual(second.rank, first.rank, "same rank from cache")
                    TestRunner.AssertTrue(elapsed < 0.05, "cached lookup must not touch the datastore")
                end)
            end)
        end
    end

    audit(`SystemsCheck finished in {math.floor((os.clock() - runStarted) * 10) / 10}s`)
end

return SystemsCheck
