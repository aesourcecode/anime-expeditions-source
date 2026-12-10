-- Studio-only test helpers. Every call is refused unless this is the server of a Studio
-- playtest of Anime Expeditions Testing, and every helper only acts on Ricky's own
-- player.
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ScriptContext = game:GetService("ScriptContext")
local ServerStorage = game:GetService("ServerStorage")

local TESTING_PLACE_ID = 130969270913495
local OWNER_USER_ID = 1148018991
local LOG_LIMIT = 2000
local DEFERRED_SETTLE = 0.5
local SOURCE = { SourceType = "Command", SourceSku = "TestHarness" }
local NOTIFY_METHODS = { "SendDefault", "SendWarning", "SendSuccess", "SendMessage" }
local ERROR_TYPES = { MessageError = true, MessageWarning = true, ScriptError = true }

export type LogEntry = { Time: number, Message: string, Type: string, Trace: string? }
export type Notification = { Time: number, Kind: string, Message: string }
export type Snapshot = { UserId: number, Data: { [string]: any } }
type CheckResult = { Name: string, Passed: boolean, Detail: string? }

local TestHarness = {}

local logs: { LogEntry } = {}
local notifications: { Notification } = {}
local results: { CheckResult } = {}
local stopCapture: (() -> ())? = nil
local session: Snapshot? = nil

local function isAllowedServer(): boolean
    return RunService:IsStudio()
        and RunService:IsServer()
        and RunService:IsRunning()
        and game.PlaceId == TESTING_PLACE_ID
end

local function assertAllowed()
    assert(isAllowedServer(), "[TestHarness] only runs on the server of a Studio playtest of Anime Expeditions Testing")
end

local function record(entry: LogEntry)
    table.insert(logs, entry)
    if #logs > LOG_LIMIT then
        table.remove(logs, 1)
    end
end

if isAllowedServer() then
    LogService.MessageOut:Connect(function(message: string, messageType: Enum.MessageType)
        record({ Time = os.clock(), Message = message, Type = messageType.Name })
    end)
    ScriptContext.Error:Connect(function(message: string, trace: string, source: Instance?)
        local path = if source then source:GetFullName() else "?"
        record({ Time = os.clock(), Message = `{path}: {message}`, Type = "ScriptError", Trace = trace })
    end)
end

local function deepCopy(value: any): any
    if type(value) ~= "table" then
        return value
    end
    local result = {}
    for key, nested in value do
        result[key] = deepCopy(nested)
    end
    return result
end

local function deepEqual(a: any, b: any): boolean
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for key, value in a do
        if not deepEqual(value, b[key]) then
            return false
        end
    end
    for key in b do
        if a[key] == nil then
            return false
        end
    end
    return true
end

local function getNodes(): any
    return require(ReplicatedStorage.Nodes) :: any
end

-- // Player
function TestHarness.GetPlayer(timeout: number?): Player
    assertAllowed()
    local deadline = os.clock() + (timeout or 30)
    local player = Players:GetPlayerByUserId(OWNER_USER_ID)
    while not player and os.clock() < deadline do
        task.wait(0.2)
        player = Players:GetPlayerByUserId(OWNER_USER_ID)
    end
    assert(player, "[TestHarness] Ricky's player is not in this playtest")
    return player
end

function TestHarness.GetPlayerClass(timeout: number?): any
    local player = TestHarness.GetPlayer(timeout)
    local PlayerClasses = require(ServerStorage.Modules.PlayerClasses) :: any
    local deadline = os.clock() + (timeout or 30)
    while not PlayerClasses[player] and os.clock() < deadline do
        task.wait(0.2)
    end
    local playerClass = PlayerClasses[player]
    assert(playerClass, "[TestHarness] Ricky's player data has not loaded")
    return playerClass
end

-- // Data
function TestHarness.GetData(path: { string }): any
    return TestHarness.GetPlayerClass():Get(path)
end

function TestHarness.SetData(path: { string }, value: any)
    TestHarness.GetPlayerClass():Set(path, value)
end

function TestHarness.SnapshotData(): Snapshot
    local playerClass = TestHarness.GetPlayerClass()
    return { UserId = OWNER_USER_ID, Data = deepCopy(playerClass.Replica.Data) }
end

-- Top-level data keys that differ from the snapshot.
function TestHarness.DiffData(snapshot: Snapshot): { string }
    local current = TestHarness.GetPlayerClass().Replica.Data
    local changed = {}
    for key in current do
        if snapshot.Data[key] == nil then
            table.insert(changed, key)
        end
    end
    for key, value in snapshot.Data do
        if not deepEqual(current[key], value) then
            table.insert(changed, key)
        end
    end
    return changed
end

-- Writes back every top-level key that changed since the snapshot, once deferred writes
-- have landed.
function TestHarness.RestoreData(snapshot: Snapshot): { string }
    assert(snapshot.UserId == OWNER_USER_ID, "[TestHarness] snapshot belongs to another player")
    local playerClass = TestHarness.GetPlayerClass()
    task.wait(DEFERRED_SETTLE)
    local changed = TestHarness.DiffData(snapshot)
    for _, key in changed do
        playerClass:Set({ key }, deepCopy(snapshot.Data[key]))
    end
    return changed
end

-- // Items
function TestHarness.GiveItem(name: string, amount: number?): number?
    return TestHarness.GetPlayerClass():AddItem(name, amount or 1, true, SOURCE)
end

function TestHarness.GetItemAmount(name: string): number
    return TestHarness.GetPlayerClass():GetAssetAmount(name) or 0
end

-- Same path as the inventory Use button.
function TestHarness.UseItem(name: string, ...: any): any
    return TestHarness.GetPlayerClass():Request_UseItem(name, ...)
end

-- // Notifications
function TestHarness.CaptureNotifications()
    if stopCapture then
        return
    end
    local playerClass = TestHarness.GetPlayerClass()
    for _, method in NOTIFY_METHODS do
        assert(rawget(playerClass, method) == nil, `[TestHarness] {method} is already overridden`)
        local original = playerClass[method]
        playerClass[method] = function(self: any, message: any, ...: any)
            table.insert(notifications, { Time = os.clock(), Kind = method, Message = tostring(message) })
            return original(self, message, ...)
        end
    end
    stopCapture = function()
        for _, method in NOTIFY_METHODS do
            playerClass[method] = nil
        end
    end
end

function TestHarness.StopCapture()
    if stopCapture then
        stopCapture()
        stopCapture = nil
    end
end

function TestHarness.GetNotifications(since: number?, pattern: string?): { Notification }
    local found = {}
    for _, entry in notifications do
        if entry.Time < (since or 0) then
            continue
        end
        if pattern and not string.find(entry.Message, pattern, 1, true) then
            continue
        end
        table.insert(found, entry)
    end
    return found
end

-- // Matches
function TestHarness.GetGame(): any
    return getNodes().PLAYER_GET_CURRENT_GAME:InvokeSelf(TestHarness.GetPlayer())
end

local function requireGame(): any
    local currentGame = TestHarness.GetGame()
    assert(currentGame, "[TestHarness] Ricky is not in a game")
    assert(currentGame:GetGamemode() ~= "Lobby", "[TestHarness] refusing to act on the lobby showcase game")
    return currentGame
end

-- Starts a solo match for Ricky. In Studio this runs in the same server, without a
-- teleport.
function TestHarness.StartStage(
    gamemode: string,
    mapName: string,
    act: number?,
    difficulty: string?,
    timeout: number?
): any
    local player = TestHarness.GetPlayer()
    local Information = require(ReplicatedStorage.Shared.Information) :: any
    local mapInfo = Information.Maps:GetMapData(gamemode, mapName)
    assert(mapInfo, `[TestHarness] unknown map {gamemode}/{mapName}`)
    local actProgression = mapInfo.ActProgression
    local actName = if actProgression then actProgression[act or 1] else nil
    assert(not actProgression or actName, `[TestHarness] {mapName} has no act {act}`)

    local previous = TestHarness.GetGame()
    assert(
        not (previous and previous:IsActive()),
        "[TestHarness] a game is still active; win, lose or destroy it first"
    )
    getNodes().START_GAME:FireSelf({
        Players = { player },
        QueueData = {
            Gamemode = gamemode,
            MapName = mapName,
            ActName = actName,
            Difficulty = difficulty or "Normal",
            HostUserId = player.UserId
        }
    })

    local deadline = os.clock() + (timeout or 60)
    repeat
        local currentGame = TestHarness.GetGame()
        if currentGame and currentGame ~= previous then
            return currentGame
        end
        task.wait(0.25)
    until os.clock() > deadline
    error("[TestHarness] the game did not start in time")
end

function TestHarness.WaitForState(state: string, timeout: number?): boolean
    local deadline = os.clock() + (timeout or 60)
    repeat
        local currentGame = TestHarness.GetGame()
        if currentGame and currentGame:GetCurrentGameState() == state then
            return true
        end
        task.wait(0.25)
    until os.clock() > deadline
    return false
end

function TestHarness.SkipToWave(wave: number)
    requireGame():ChangeWave(wave)
end

function TestHarness.SetSpeed(speed: number)
    requireGame().TimeManager:SetSpeed(speed)
end

function TestHarness.WinNow()
    requireGame():End(true)
end

function TestHarness.LoseNow()
    requireGame():End(false)
end

function TestHarness.DestroyGame()
    requireGame():Destroy()
end

-- Reads a field of the current game's replicated data, e.g. "EncounterStage".
function TestHarness.GetGameValue(key: string): any
    local currentGame = TestHarness.GetGame()
    return currentGame and currentGame.Replica.Data[key]
end

-- // Sessions Keeps one data snapshot across several bridge calls. Always pair with
-- EndSession.
function TestHarness.BeginSession(): number
    assert(not session, "[TestHarness] a session is already running")
    session = TestHarness.SnapshotData()
    TestHarness.CaptureNotifications()
    return TestHarness.Mark()
end

-- Ends any test match, restores the snapshot, and reports keys still differing.
function TestHarness.EndSession(): { Restored: { string }, Remaining: { string } }
    local snapshot = session
    assert(snapshot, "[TestHarness] no session is running")
    TestHarness.StopCapture()
    local currentGame = TestHarness.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        pcall(TestHarness.DestroyGame)
    end
    local restored = TestHarness.RestoreData(snapshot)
    local remaining = TestHarness.DiffData(snapshot)
    session = nil
    return { Restored = restored, Remaining = remaining }
end

-- // Cmdr Runs a command as Ricky. Refused when anyone else is in the server, so targets
-- like "all" stay on Ricky.
function TestHarness.RunCmdr(text: string): string
    local player = TestHarness.GetPlayer()
    assert(#Players:GetPlayers() == 1, "[TestHarness] RunCmdr only runs in a solo playtest")
    local Cmdr = require("@game/ServerStorage/Modules/CmdrBindings") :: any
    return Cmdr.Dispatcher:EvaluateAndRun(text, player)
end

-- // Logs
function TestHarness.Mark(): number
    assertAllowed()
    return os.clock()
end

function TestHarness.GetLogs(since: number?, pattern: string?): { LogEntry }
    assertAllowed()
    local found = {}
    for _, entry in logs do
        if entry.Time < (since or 0) then
            continue
        end
        if pattern and not string.find(entry.Message, pattern, 1, true) then
            continue
        end
        table.insert(found, entry)
    end
    return found
end

function TestHarness.GetErrors(since: number?, pattern: string?): { LogEntry }
    local found = {}
    for _, entry in TestHarness.GetLogs(since, pattern) do
        if ERROR_TYPES[entry.Type] then
            table.insert(found, entry)
        end
    end
    return found
end

-- // Results
function TestHarness.Check(name: string, condition: any, detail: string?): boolean
    assertAllowed()
    local passed = condition and true or false
    table.insert(results, { Name = name, Passed = passed, Detail = detail })
    print(`[TestHarness] {if passed then "PASS" else "FAIL"} {name}{if detail then `: {detail}` else ""}`)
    return passed
end

function TestHarness.Summary(): { Passed: number, Failed: number, Failures: { string } }
    assertAllowed()
    local summary = { Passed = 0, Failed = 0, Failures = {} }
    for _, result in results do
        if result.Passed then
            summary.Passed += 1
        else
            summary.Failed += 1
            table.insert(summary.Failures, result.Name)
        end
    end
    print(`[TestHarness] SUMMARY {summary.Passed} passed, {summary.Failed} failed{if summary.Failed > 0
        then `: {table.concat(summary.Failures, ", ")}`
        else ""}`)
    table.clear(results)
    return summary
end

return TestHarness
