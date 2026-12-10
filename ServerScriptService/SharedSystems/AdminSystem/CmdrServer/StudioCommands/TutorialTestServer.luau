local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

const TESTING_PLACE_ID = 130969270913495
const OWNER_USER_ID = 1148018991
const LEFTOVER_MESSAGE =
    "A tutorial test was left running when play stopped. Run TutorialTest end to put your tutorial data back."

-- Runs DevTools.Scenarios.Tutorial the same way the DevTools bridge does. Each
-- start/lobby/quests snapshots the executor's data; end restores it. The scenario also
-- saves Tutorial.TestRestore in the profile, so end can still undo a test after play
-- stopped and the snapshot was lost.
local running = false

local function getLeftover(player: Player): boolean
    local playerClass = PlayerClasses[player]
    return playerClass ~= nil and playerClass:Get({ "Tutorial", "TestRestore" }) ~= nil
end

if RunService:IsStudio() and game.PlaceId == TESTING_PLACE_ID then
    local function checkLeftover(player: Player)
        if player.UserId ~= OWNER_USER_ID then
            return
        end
        local deadline = os.clock() + 60
        while player.Parent and not PlayerClasses[player] and os.clock() < deadline do
            task.wait(1)
        end
        task.wait(5)
        if not running and getLeftover(player) then
            PlayerClasses[player]:SendDefault(LEFTOVER_MESSAGE, 15)
        end
    end
    Players.PlayerAdded:Connect(checkLeftover)
    for _, player in Players:GetPlayers() do
        task.spawn(checkLeftover, player)
    end
end

local function runScenario(action: string, ...: any): any
    local devTools = ServerStorage:FindFirstChild("DevTools")
    local harness = devTools and devTools:FindFirstChild("TestHarness")
    local scenarios = devTools and devTools:FindFirstChild("Scenarios")
    local scenario = scenarios and scenarios:FindFirstChild("Tutorial")
    assert(harness and scenario, "DevTools tutorial scenario is missing")
    return (require(scenario) :: any)(require(harness) :: any, action, ...)
end

return function(context, action: string, questStep: number?)
    local executor: Player = context.Executor
    if not RunService:IsStudio() or game.PlaceId ~= TESTING_PLACE_ID or executor.UserId ~= OWNER_USER_ID then
        return "TutorialTest only runs for Ricky in a Studio playtest of Anime Expeditions Testing."
    end

    if action == "end" then
        if not running then
            if not getLeftover(executor) then
                return "No tutorial test is running."
            end
            local success, result = pcall(runScenario, "Recover")
            if not success then
                return `Recover failed: {result}`
            end
            local tutorial = result.Tutorial or {}
            return `Recovered a test left from an earlier playtest: tutorial {tutorial.Status} at step {tutorial.Step}. Items aren't rolled back (gems since that start: {result.GemsSinceStart or 0}).`
        end
        local success, result = pcall(runScenario, "End")
        if not success then
            return `Restore failed: {result}`
        end
        running = false
        if #result.Remaining > 0 then
            return `Restored, but these still differ: {table.concat(result.Remaining, ", ")}`
        end
        return "Your data is restored."
    end

    if running or getLeftover(executor) then
        return "A tutorial test is already running. Run TutorialTest end first."
    end
    if action == "quests" and questStep and (questStep < 30 or questStep > 33) then
        return "Quest step must be between 30 and 33."
    end

    local scenarioAction = if action == "start"
        then "Begin"
        elseif action == "lobby" then "BeginLobby"
        else "BeginQuests"
    local success, result = pcall(runScenario, scenarioAction, if action == "quests" then questStep or 30 else nil)
    if not success then
        if string.find(tostring(result), "session is already running", 1, true) then
            running = true
            return "A tutorial test is already running. Run TutorialTest end first."
        end
        -- Roll back a half-started test so no snapshot is left behind.
        pcall(runScenario, "End")
        return `TutorialTest {action} failed and your data was restored: {result}`
    end
    running = true
    local tutorial = result.Tutorial or {}
    return `Tutorial test started at step {tutorial.Step}. Run TutorialTest end before stopping play to restore your data.`
end
