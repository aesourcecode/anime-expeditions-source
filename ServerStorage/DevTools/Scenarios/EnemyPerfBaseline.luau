-- Studio-only enemy pipeline baseline on Ricky's player. Driven step by step through the
-- bridge: bridge:Invoke("Scenario", "EnemyPerfBaseline", action, ...) Actions: Begin,
-- Fill(target), Damage(enabled), Sample(seconds), GetSample, SetHealthBars(enabled),
-- Status, End, SetStream(on), InstallProbe, ServerSnapshot, Kill(count),
-- SpawnSummons(count), SummonSnapshot, KillSummons(count), FrameSample(seconds),
-- GetFrameSample.
local Stats = game:GetService("Stats")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local PROBE_NAME = "EnemyStreamProbe"

local SANDBOX_MAP = "HuecoMundo"
local ENEMY_HEALTH = 99999999
local ENEMY_SPEED = 0.01
local DAMAGE_INTERVAL = 0.1
local DAMAGE_AMOUNT = 5
local SPAWN_BATCH = 25

type State = {
    Snapshot: any?,
    DamageThread: thread?,
    DamageTicks: number,
    DamageErrors: number,
    LastDamageError: string?,
    Sample: { [string]: any }?,
    Sampling: boolean
}

local state: State = {
    Snapshot = nil,
    DamageThread = nil,
    DamageTicks = 0,
    DamageErrors = 0,
    LastDamageError = nil,
    Sample = nil,
    Sampling = false
}

local function getTestGame(H: any): any
    local currentGame = H.GetGame()
    assert(
        currentGame and currentGame:GetGamemode() == "Sandbox",
        "[EnemyPerfBaseline] no Sandbox test game is running"
    )
    return currentGame
end

local function aliveEnemies(currentGame: any): { any }
    local alive = {}
    for _, enemy in currentGame.Enemies do
        if enemy.Alive and enemy.Replica and not enemy.Replica.Destroyed then
            table.insert(alive, enemy)
        end
    end
    return alive
end

local function aliveSummons(currentGame: any): { any }
    local alive = {}
    for _, summon in currentGame.Summons do
        if summon.Alive and summon.Replica and not summon.Replica.Destroyed then
            table.insert(alive, summon)
        end
    end
    return alive
end

local frameSample: { [string]: any }? = nil
local frameSampling = false
local streamOriginal: any = nil
local streamOriginalSaved = false

local function stopDamage()
    if state.DamageThread then
        task.cancel(state.DamageThread)
        state.DamageThread = nil
    end
end

local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

local actions = {}

function actions.Begin(H: any): { [string]: any }
    assert(not state.Snapshot, "[EnemyPerfBaseline] already begun; call End first")
    state.Snapshot = H.SnapshotData()
    endActiveGame(H)
    local started, startErr = pcall(H.StartStage, "Sandbox", SANDBOX_MAP)
    local currentGame = H.GetGame()
    assert(
        currentGame and currentGame:GetGamemode() == "Sandbox",
        `[EnemyPerfBaseline] Sandbox did not start: {tostring(startErr)}`
    )
    local voteDeadline = os.clock() + 15
    while os.clock() < voteDeadline and not currentGame:IsActive() do
        local votePrompt = currentGame.Maid.GameMaid and currentGame.Maid.GameMaid.VotePrompt
        if votePrompt and votePrompt.Request_Response then
            pcall(votePrompt.Request_Response, votePrompt, H.GetPlayer(), true)
        end
        task.wait(0.5)
    end
    return { Started = started, Active = currentGame:IsActive(), GameID = currentGame.GameID }
end

function actions.Fill(H: any, target: number): { [string]: any }
    local currentGame = getTestGame(H)
    local modelName = currentGame:GetModelNameFromType("Basic 1")
    local baseInfo = currentGame:GetSandboxEnemyInfo({
        Name = modelName,
        ModelName = modelName,
        Health = ENEMY_HEALTH,
        Speed = ENEMY_SPEED,
        Modifiers = {}
    })
    assert(baseInfo, `[EnemyPerfBaseline] no sandbox info for {tostring(modelName)}`)
    local path = currentGame.MapClass:GetPath(baseInfo.PathIndex)
    local waypointCount = if path then #path else 2

    local spawned = 0
    while #aliveEnemies(currentGame) < target do
        for _ = 1, SPAWN_BATCH do
            if #aliveEnemies(currentGame) >= target then
                break
            end
            local info = table.clone(baseInfo)
            info.Modifiers = {}
            -- Spread enemies along the path so the camera sees a realistic spread.
            info.WaypointIndex = math.random(1, math.max(1, waypointCount - 1))
            info.PathProgress = math.random()
            currentGame:SpawnEnemy(info)
            spawned += 1
        end
        task.wait()
    end
    return { Alive = #aliveEnemies(currentGame), Spawned = spawned, ModelName = modelName }
end

-- mode "full" (default) calls TakeDamage; "health" only calls SetHealth with the same
-- delta (no damage numbers, no TakeDamage extras). interval defaults to DAMAGE_INTERVAL.
function actions.Damage(H: any, enabled: boolean, mode: string?, interval: number?): { [string]: any }
    stopDamage()
    if enabled then
        local currentGame = getTestGame(H)
        state.DamageTicks = 0
        state.DamageErrors = 0
        state.LastDamageError = nil
        state.DamageThread = task.spawn(function()
            while true do
                local targets = aliveEnemies(currentGame)
                for _, summon in aliveSummons(currentGame) do
                    table.insert(targets, summon)
                end
                for _, enemy in targets do
                    local ok, err
                    if mode == "health" then
                        ok, err = pcall(enemy.SetHealth, enemy, enemy:GetHealth() - DAMAGE_AMOUNT)
                    else
                        ok, err = pcall(enemy.TakeDamage, enemy, DAMAGE_AMOUNT, {
                            Damage = DAMAGE_AMOUNT,
                            AttackType = "Default"
                        })
                    end
                    if not ok then
                        state.DamageErrors += 1
                        state.LastDamageError = tostring(err)
                    end
                end
                state.DamageTicks += 1
                task.wait(interval or DAMAGE_INTERVAL)
            end
        end)
    end
    return {
        Enabled = enabled,
        Ticks = state.DamageTicks,
        Errors = state.DamageErrors,
        LastError = state.LastDamageError
    }
end

-- Samples server Stats in the background; read the result with GetSample.
function actions.Sample(H: any, seconds: number): boolean
    assert(not state.Sampling, "[EnemyPerfBaseline] a sample is already running")
    local currentGame = getTestGame(H)
    state.Sampling = true
    state.Sample = nil
    task.spawn(function()
        local sendSum, heartbeatSum, count = 0, 0, 0
        local sendMax, heartbeatMax = 0, 0
        local aliveMin, aliveMax = math.huge, 0
        local deadline = os.clock() + seconds
        while os.clock() < deadline do
            task.wait(0.5)
            local send = Stats.DataSendKbps
            local heartbeat = Stats.HeartbeatTimeMs
            local alive = #aliveEnemies(currentGame)
            sendSum += send
            heartbeatSum += heartbeat
            count += 1
            sendMax = math.max(sendMax, send)
            heartbeatMax = math.max(heartbeatMax, heartbeat)
            aliveMin = math.min(aliveMin, alive)
            aliveMax = math.max(aliveMax, alive)
        end
        state.Sample = {
            Samples = count,
            DataSendKbpsAvg = sendSum / math.max(count, 1),
            DataSendKbpsMax = sendMax,
            HeartbeatTimeMsAvg = heartbeatSum / math.max(count, 1),
            HeartbeatTimeMsMax = heartbeatMax,
            AliveMin = aliveMin,
            AliveMax = aliveMax,
            DamageTicks = state.DamageTicks,
            DamageErrors = state.DamageErrors
        }
        state.Sampling = false
    end)
    return true
end

function actions.GetSample(H: any): { [string]: any }?
    return state.Sample
end

function actions.SetHealthBars(H: any, enabled: boolean): boolean
    H.SetData({ "Settings", "DisplayHealthBars" }, enabled)
    return H.GetData({ "Settings", "DisplayHealthBars" })
end

function actions.Status(H: any): { [string]: any }
    local currentGame = H.GetGame()
    local isSandbox = currentGame ~= nil and currentGame:GetGamemode() == "Sandbox"
    return {
        InSandbox = isSandbox,
        Alive = if isSandbox then #aliveEnemies(currentGame) else 0,
        Damaging = state.DamageThread ~= nil,
        DamageTicks = state.DamageTicks,
        DamageErrors = state.DamageErrors,
        LastDamageError = state.LastDamageError,
        HasSnapshot = state.Snapshot ~= nil
    }
end

-- Turns the packed enemy stream on or off on the live server module. Off removes the
-- attribute.
function actions.SetStream(H: any, on: boolean): any
    H.GetPlayer()
    local module = ServerScriptService.GameSystems.EnemySystem.EnemyStream
    if not streamOriginalSaved then
        streamOriginal = module:GetAttribute("Enabled")
        streamOriginalSaved = true
    end
    module:SetAttribute("Enabled", if on then true else nil)
    return module:GetAttribute("Enabled")
end

-- Clones the client probe into Ricky's PlayerGui.
function actions.InstallProbe(H: any): boolean
    local playerGui = H.GetPlayer():WaitForChild("PlayerGui")
    local existing = playerGui:FindFirstChild(PROBE_NAME)
    if existing then
        existing:Destroy()
    end
    local probe = ServerStorage.DevTools[PROBE_NAME]:Clone()
    probe.Parent = playerGui
    return true
end

function actions.ServerSnapshot(H: any): { [string]: any }
    local currentGame = getTestGame(H)
    local result = {}
    for _, enemy in aliveEnemies(currentGame) do
        local data = enemy.Replica.Data
        result[tostring(enemy.Replica.Id)] = {
            Health = data.Health,
            Shield = data.Shield,
            DecayedHealth = data.DecayedHealth,
            Overhealth = data.Overhealth,
            MaxOverhealth = data.MaxOverhealth,
            Damage = data.Damage
        }
    end
    return result
end

-- Kills up to count alive enemies at once with one big hit each. Returns their ids.
function actions.Kill(H: any, count: number): { string }
    local currentGame = getTestGame(H)
    local killed = {}
    for _, enemy in aliveEnemies(currentGame) do
        if #killed >= count then
            break
        end
        table.insert(killed, tostring(enemy.Replica.Id))
        pcall(enemy.TakeDamage, enemy, ENEMY_HEALTH * 2, {
            Damage = ENEMY_HEALTH * 2,
            AttackType = "Default"
        })
    end
    return killed
end

-- Spawns summons through GameClass:SpawnSummon, the same call the Summon1 card bonus
-- makes.
function actions.SpawnSummons(H: any, count: number): { [string]: any }
    local currentGame = getTestGame(H)
    local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo) :: any
    local config = GameUpgradesInfo:GetBonus("Summon1")
    local spawned = {}
    for _ = 1, count do
        local pathIndex = currentGame.MapClass:GetRandomPath(true) or 1
        local summon = currentGame:SpawnSummon({
            ModelName = config.SummonModelName,
            Name = config.SummonName,
            Health = 1_000,
            Speed = ENEMY_SPEED,
            PathIndex = pathIndex,
            WaypointIndex = 1,
            PathProgress = math.random()
        })
        if summon then
            table.insert(spawned, tostring(summon.Replica.Id))
        end
    end
    return { Spawned = spawned, ModelName = config.SummonModelName }
end

function actions.SummonSnapshot(H: any): { [string]: any }
    local currentGame = getTestGame(H)
    local result = {}
    for _, summon in aliveSummons(currentGame) do
        local data = summon.Replica.Data
        result[tostring(summon.Replica.Id)] = {
            Health = data.Health,
            Damage = data.Damage,
            Shield = data.Shield,
            DamageMultiplier = summon.DamageMultiplier
        }
    end
    return result
end

function actions.KillSummons(H: any, count: number): { string }
    local currentGame = getTestGame(H)
    local killed = {}
    for _, summon in aliveSummons(currentGame) do
        if #killed >= count then
            break
        end
        table.insert(killed, tostring(summon.Replica.Id))
        pcall(summon.TakeDamage, summon, 1_000_000, {
            Damage = 1_000_000,
            AttackType = "Default"
        })
    end
    return killed
end

-- Records the server's Stats.HeartbeatTimeMs and Heartbeat step every frame in the
-- background.
function actions.FrameSample(H: any, seconds: number): boolean
    assert(not frameSampling, "[EnemyPerfBaseline] a frame sample is already running")
    H.GetPlayer()
    frameSampling = true
    frameSample = nil
    local heartbeatTimes, steps = {}, {}
    local connection = RunService.Heartbeat:Connect(function(step: number)
        table.insert(heartbeatTimes, Stats.HeartbeatTimeMs)
        table.insert(steps, step * 1000)
    end)
    task.delay(seconds, function()
        connection:Disconnect()
        local function summarize(values: { number }): { [string]: number }
            local sorted = table.clone(values)
            table.sort(sorted)
            local sum, over8, over16 = 0, 0, 0
            for _, value in sorted do
                sum += value
                if value > 8 then
                    over8 += 1
                end
                if value > 16 then
                    over16 += 1
                end
            end
            return {
                Frames = #sorted,
                Avg = sum / math.max(#sorted, 1),
                P99 = sorted[math.max(1, math.floor(#sorted * 0.99))] or 0,
                Max = sorted[#sorted] or 0,
                Over8 = over8,
                Over16 = over16
            }
        end
        frameSample = {
            HeartbeatTimeMs = summarize(heartbeatTimes),
            StepMs = summarize(steps)
        }
        frameSampling = false
    end)
    return true
end

function actions.GetFrameSample(H: any): { [string]: any }?
    return frameSample
end

-- Sets one of Ricky's settings (restored by End through the data snapshot).
function actions.SetSetting(H: any, name: string, value: any): any
    H.SetData({ "Settings", name }, value)
    return H.GetData({ "Settings", name })
end

-- Runs a list of { action, args, seconds } phases in the background, e.g. for interleaved
-- A/B tests.
function actions.Schedule(H: any, phases: { any }): number
    task.spawn(function()
        for _, phase in phases do
            local callback = actions[phase[1]]
            if callback then
                pcall(callback, H, table.unpack(phase[2] or {}))
            end
            task.wait(phase[3] or 0)
        end
    end)
    return #phases
end

-- Spawns enemies of any model through GameClass:SpawnEnemy (the call event waves make),
-- walking.
function actions.SpawnModel(H: any, modelName: string, count: number): { [string]: any }
    local currentGame = getTestGame(H)
    local spawned = {}
    for _ = 1, count do
        local enemy = currentGame:SpawnEnemy({
            Name = modelName,
            ModelName = modelName,
            Type = "Basic 1",
            Health = ENEMY_HEALTH,
            MaxHealth = ENEMY_HEALTH,
            Speed = 2,
            Sandbox = true
        })
        if enemy then
            table.insert(spawned, tostring(enemy.Replica.Id))
        end
    end
    return { Spawned = spawned }
end

-- Measurement aid for play sessions only: puts copies of the archived Animation Editor
-- saves back into this session's Hollow templates, so a "before" build can be measured.
-- Gone when play stops.
function actions.RestoreHollowSavesForBaseline(H: any): { string }
    H.GetPlayer()
    assert(RunService:IsRunning(), "[EnemyPerfBaseline] play sessions only")
    local archive = ServerStorage:FindFirstChild("AnimEditorSavesArchive_20261017")
    local slot = archive and archive:FindFirstChild("1_Hollow")
    assert(slot, "[EnemyPerfBaseline] Hollow saves are not in the archive")
    local result = {}
    for _, template in ServerStorage.Assets.Enemies:GetDescendants() do
        if template.Name == "Hollow" and template:IsA("Model") and not template:FindFirstChild("AnimSaves") then
            for _, container in slot:GetChildren() do
                container:Clone().Parent = template
            end
            table.insert(result, `{template:GetFullName()}={#template:GetDescendants()}`)
        end
    end
    return result
end

function actions.End(H: any): { [string]: any }
    stopDamage()
    -- Put the stream switch back the way the playtest started.
    if streamOriginalSaved then
        ServerScriptService.GameSystems.EnemySystem.EnemyStream:SetAttribute("Enabled", streamOriginal)
        streamOriginalSaved = false
    end
    local playerGui = H.GetPlayer():FindFirstChild("PlayerGui")
    local probe = playerGui and playerGui:FindFirstChild(PROBE_NAME)
    if probe then
        probe:Destroy()
    end
    pcall(endActiveGame, H)
    local snapshot = state.Snapshot
    local restored, remaining = {}, {}
    if snapshot then
        restored = H.RestoreData(snapshot)
        remaining = H.DiffData(snapshot)
    end
    state.Snapshot = nil
    state.Sample = nil
    return { Restored = restored, Remaining = remaining }
end

return function(H: any, action: string, ...: any): any
    local callback = actions[action]
    assert(callback, `[EnemyPerfBaseline] unknown action {tostring(action)}`)
    return callback(H, ...)
end
