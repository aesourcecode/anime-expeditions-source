local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
    return
end

local Tests = script.Parent.Tests

local TestRunner = require(Tests.TestRunner)
local ScoringTest = require(Tests.ScoringTest)
local RewardPoolTest = require(Tests.RewardPoolTest)
local TeamKeyTest = require(Tests.TeamKeyTest)
local SeasonTest = require(Tests.SeasonTest)
local BracketsTest = require(Tests.BracketsTest)
local DatastoreTest = require(Tests.DatastoreTest)
local LeaderboardTest = require(Tests.LeaderboardTest)
local PlayerFlowTest = require(Tests.PlayerFlowTest)
local StressTest = require(Tests.StressTest)
local SystemsCheck = require(Tests.SystemsCheck)

print("\n########## TournamentSystem test suite starting ##########")

ScoringTest.Run()
TeamKeyTest.Run()
RewardPoolTest.Run()
SeasonTest.Run()
BracketsTest.Run()
DatastoreTest.Run()
LeaderboardTest.Run()
PlayerFlowTest.Run()
StressTest.Run()

-- Cross-system check: Utils backoff/gate, communicator, LeaderboardClass. Includes
-- [SYSCHECK] deployment-audit lines - include them when sharing logs.
SystemsCheck.Run()

TestRunner.PrintSummary()

print("########## TournamentSystem test suite finished ##########\n")
