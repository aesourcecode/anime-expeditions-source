local ServerScriptService = game:GetService("ServerScriptService")

local TestRunner = require(script.Parent.TestRunner)

local DatastoreTest = {}

local function newMockParams(id: string)
    local params = { Id = id }

    function params:GetCurrentSeason(): number
        return 1
    end

    function params:GetDataKey(): string
        return "DatastoreTest"
    end

    function params:GetDataStoreName(season: number, bracketName: string, dataKey: string?): string
        return `DatastoreTest_{dataKey or "DatastoreTest"}_{season}_{bracketName}`
    end

    return params
end

local function isEnvironmentStorageError(err: any): boolean
    return tostring(err):find("must publish") ~= nil
end

function DatastoreTest.Run()
    local Root = ServerScriptService.SharedSystems.TournamentSystem

    local BaseDatastore = TestRunner.RequireOrSkip("Datastore", function()
        return require(Root.TournamentClass.BaseDatastore)
    end)

    if not BaseDatastore then
        return
    end

    TestRunner.Suite("Datastore.PureGuards", function(suite)
        suite.Test(
            "SaveTeamScore rejects a score that doesn't beat the current highest, before touching the network",
            function()
                local datastore = BaseDatastore.new(newMockParams("DatastoreTestGuard"))
                local saved = datastore:SaveTeamScore("1", "1001", 50, 100)
                TestRunner.AssertTrue(not saved, "a newScore of 50 must not overwrite a currentHighest of 100")
                datastore:Destroy()
            end
        )

        suite.Test("SaveTeamScore rejects a tie (strictly greater is required)", function()
            local datastore = BaseDatastore.new(newMockParams("DatastoreTestGuardTie"))
            local saved = datastore:SaveTeamScore("1", "1001", 100, 100)
            TestRunner.AssertTrue(not saved, "an equal score must not count as an improvement")
            datastore:Destroy()
        end)
    end)

    TestRunner.Suite("Datastore.Persistence", function(suite)
        local datastore = BaseDatastore.new(newMockParams("DatastoreTestPersist"))

        suite.Test("SetTeamData -> GetTeamData round-trips a team's data", function()
            local teamData = { HighestScore = 42, BracketName = "1", Key = "1001,1002" }
            datastore:SetTeamData("1", "1001,1002", teamData)

            local fetched, ok = datastore:GetTeamData("1", "1001,1002")

            if not ok and fetched == nil then
                TestRunner.Skip(
                    "Datastore.Persistence",
                    "SetTeamData -> GetTeamData round-trips a team's data",
                    "DataStoreService unavailable in this place"
                )
                return
            end

            TestRunner.AssertTrue(ok, "GetTeamData should report success once the write has landed")
            TestRunner.AssertEqual(fetched.HighestScore, 42, "fetched HighestScore should match what was written")
            TestRunner.AssertEqual(fetched.BracketName, "1", "fetched BracketName should match what was written")
        end)

        suite.Test("RemoveTeamData clears a team's entry", function()
            datastore:SetTeamData("1", "removeMe", { HighestScore = 1, BracketName = "1", Key = "removeMe" })
            datastore:RemoveTeamData("1", "removeMe")

            local fetched, ok = datastore:GetTeamData("1", "removeMe")

            if not ok then
                TestRunner.Skip(
                    "Datastore.Persistence",
                    "RemoveTeamData clears a team's entry",
                    "DataStoreService unavailable in this place"
                )
                return
            end

            TestRunner.AssertTrue(fetched == nil, "a removed team should read back as nil")
        end)

        datastore:Destroy()
    end)
end

return DatastoreTest
