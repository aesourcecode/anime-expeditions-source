local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StarrkRiftInfo = require(ReplicatedStorage.Shared.Information.Events.StarrkRift)
local Constants = require(script.Constants)
local Assignments = require(script.Assignments)
local Entity = require(script.Entity)
local Paths = require(script.Paths)

type Game = Entity.Game & { Gates: { [number]: Entity.Gate } }

local Gates = {}

function Gates.Reset(game: Game)
    for _, gate in game.Gates do
        gate.Open = false
        gate.Opening = false
        gate.Spawning = false
        gate.SpawnStopped = true
    end
    table.clear(game.Gates)

    Assignments.Reset(game)
    Paths.Reset(game)
    Assignments.RefreshUnitRelocate(game)
end

function Gates.FinishClear(game: Game, gate: Entity.Gate)
    if gate.Cleared then
        return
    end

    gate.Cleared = true
    gate.Spawning = false
    gate.SpawnStopped = true
    gate.Open = false
    gate.Opening = false

    Entity.ClearPathEntities(game, gate.PathIndex)

    local pathKey = Paths.GetPathKey(game, gate.PathIndex)
    if pathKey and game.MapClass then
        game.MapClass:DisablePath(pathKey)
    end
    Paths.SetPathVisible(game, gate.PathIndex, false)
    Paths.SetPortalSideVisibility(game, gate.PathIndex, "Base", false)
    Assignments.ClearGate(game, gate.PathIndex)
    Assignments.RestoreRelocateCharges(game)
    print(`gate cleared on path {gate.PathIndex}`)
end

function Gates.StopSpawning(game: Game, gate: Entity.Gate)
    if gate.Cleared or gate.SpawnStopped then
        return
    end

    gate.SpawnStopped = true
    gate.Spawning = false
    gate.Opening = false
    Paths.SetPortalSideVisibility(game, gate.PathIndex, "Spawner", false)
    Assignments.ShowGate(game, gate.PathIndex)
    if not Entity.HasGateMinions(game, gate.PathIndex) then
        Gates.FinishClear(game, gate)
    end
end

function Gates.Open(game: Game, pathIndex: number): boolean
    local pathKey = Paths.GetPathKey(game, pathIndex)
    if not pathKey then
        warn(`no path {pathIndex}, gate did not open`)
        return false
    end

    local gates = game.Gates
    local existingGate = gates[pathIndex]
    if existingGate and (existingGate.Open or existingGate.Opening) then
        return true
    end

    local gate: Entity.Gate = {
        Open = false,
        Opening = true,
        PathIndex = pathIndex,
        GateNumber = Paths.GetGateNumber(game, pathIndex),
        EnemyType = "Basic 1",
        Closing = false,
        SentPlayer = nil,
        SentUnitId = nil,
        ReturnMove = nil
    }
    gates[pathIndex] = gate

    Assignments.ShowGate(game, pathIndex)
    Paths.SetPathVisible(game, pathIndex, true)
    Paths.SetPortalSideVisibility(game, pathIndex, "Spawner", true)
    Entity.SpawnGateCore(game, gate, function()
        Gates.StopSpawning(game, gate)
    end)
    Assignments.RestoreRelocateCharges(game)
    print(`gate opening on path {pathIndex}`)

    game.TimeManager:Delay(Constants.GateOpenDelay, function()
        if not gate.Opening or gate.SpawnStopped or not game.IsActive or not game:IsActive() then
            return
        end

        gate.Opening = false
        gate.Open = true
        gate.Spawning = true
        game.MapClass:EnablePath(pathKey)
        Paths.SetPortalSideVisibility(game, pathIndex, "Base", true)
        if gate.Core then
            gate.Core:MakeTargetable()
        end
        game:SendGameWarning({
            Text = "A gate opened on a side path.",
            Duration = 5,
            UseOsTime = true
        })
        print(`gate opened on path {pathIndex}`)
        local expireSeconds = Entity.GetExpireSeconds(game)
        Assignments.ShowGate(game, pathIndex, expireSeconds)

        game.TimeManager:Delay(expireSeconds, function()
            if not gate.Spawning or gate.SpawnStopped or not game.IsActive or not game:IsActive() then
                return
            end
            Entity.DestroyGateCore(gate)
            Gates.StopSpawning(game, gate)
            print(`gate expired on path {pathIndex}`)
        end)

        task.spawn(function()
            Entity.EnemySpawnLoop(game, gate, function()
                Gates.FinishClear(game, gate)
            end)
        end)
    end)
    return true
end

function Gates.TryOpenForWave(game: Game, wave: number)
    if not table.find(StarrkRiftInfo.GateWaves, wave) then
        return
    end

    local inactivePaths = Paths.GetInactiveGatePaths(game)
    if #inactivePaths == 0 then
        warn(`no inactive gate for wave {wave}`)
        return
    end

    local pathIndex = inactivePaths[math.random(1, #inactivePaths)]
    Gates.Open(game, pathIndex)
end

function Gates.SendUnit(): boolean
    return false
end

function Gates.Close(game: Game, pathIndex: number): boolean
    local gate = game.Gates[pathIndex]
    if not gate or gate.Cleared or not (gate.Open or gate.Opening) then
        return false
    end

    Entity.DestroyGateCore(gate)
    Gates.StopSpawning(game, gate)
    print(`gate close forced on path {pathIndex}`)
    return true
end

return Gates
