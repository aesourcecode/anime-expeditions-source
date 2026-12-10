local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

if not RunService:IsStudio() then
    return
end

local BaseBrackets = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass.BaseBrackets)

local mockParams = {
    Id = "TestTournamentIdk",
    MaxBrackets = 3
}

function mockParams:GetCurrentSeason()
    return 1
end
function mockParams:GetDataKey()
    return "Test"
end

local brackets = BaseBrackets.new(mockParams)

local function printFreshCounts()
    brackets:Reset() -- drops caches (and flushes any pending deltas first)
    task.wait(1)
    print(HttpService:JSONEncode(brackets:GetTeamCounts()))
end

-- basic incrementing :)

brackets:IncrementCounter("1")
brackets:IncrementCounter("1")
brackets:IncrementCounter("1")
warn("basic increment test")
printFreshCounts()

-- throttle test: increments are batched locally, so 100 calls should return instantly and
-- cost a single UpdateAsync on flush

local calls = 100
local startTime = os.clock()
local finished = 0

for i = 1, calls do
    task.spawn(function()
        brackets:IncrementCounter("2")
        finished += 1
    end)
end

repeat
    task.wait(0.15)
until finished >= calls or os.clock() - startTime > 30
local timeElapsed = os.clock() - startTime
print(
    `fired {calls} calls of the function IncrementCounter("2"), {finished}/{calls} threads returned elapsed in {timeElapsed}/s`
)

warn("FRESHCOUNT (includes local pending deltas):")
print(HttpService:JSONEncode(brackets:GetTeamCounts()))

-- force the batched deltas into the datastore and verify
brackets:FlushCounters()

task.wait(2)

local dataStore = brackets:GetCounterDatastore()
local ok, saved = pcall(function()
    return dataStore:GetAsync("BRACKETS")
end)

print("testing if it saved", ok, saved and HttpService:JSONEncode(saved) or "its nil :(")

task.wait(30)

warn(`final count`)
printFreshCounts()
