local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local StarrkRiftInfo = require(ReplicatedStorage.Shared.Information.Events.StarrkRift)
local Constants = require(script.Parent.Constants)

export type Game = typeof(require("@game/ServerScriptService/GameSystems/Gameplay/ServerGameplay/GameClass").new())
type Enemy = typeof(((nil :: any) :: Game).Enemies[1])

export type Gate = {
    Cleared: boolean?,
    Closing: boolean,
    Core: Enemy?,
    EnemyType: string,
    GateNumber: number,
    Open: boolean,
    Opening: boolean,
    PathIndex: number,
    ReturnMove: boolean?,
    SentPlayer: Player?,
    SentUnitId: string?,
    SpawnStopped: boolean?,
    Spawning: boolean?
}

local Entity = {}

local function EnemyHasTag(enemy: Enemy, tagName: string): boolean
    local replica = enemy.Replica
    local tags = replica and replica.Data and replica.Data.Tags
    return tags ~= nil and table.find(tags, tagName) ~= nil
end

local function GetGateScaling(game: Game)
    local parameters = table.clone((game.GetParameters :: (unknown) -> {})(game))
    parameters.Type = "Gate"
    return Information.Maps:GetMapScaling(parameters)
end

local function GetFormulaValue(scaling, key: string, fallback: number): number
    local values = scaling and scaling[key]
    local value = values and values[1]
    if typeof(value) == "number" then
        return value
    end
    return fallback
end

local function GetScaledEnemyHealth(game: Game, enemyType: string, wave: number, scalingKey: string): number
    local gateScaling = GetGateScaling(game)
    local savedScaling = game.Scaling
    if gateScaling then
        game.Scaling = gateScaling
    end
    local health = game:GetEnemyHealth({ Type = enemyType }, wave) * game:GetHealthScaling(wave)
    game.Scaling = savedScaling
    return health * GetFormulaValue(gateScaling, scalingKey, 1)
end

function Entity.GetExpireSeconds(game: Game): number
    return GetFormulaValue(GetGateScaling(game), "GateExpiration", StarrkRiftInfo.GateExpireSeconds)
end

local function WatchGateMinion(game: Game, gate: Gate, enemy: Enemy, onCleared: () -> ())
    enemy.Destroyed:Once(function()
        if gate.Spawning or gate.Cleared or not game.IsActive or not game:IsActive() then
            return
        end
        if Entity.HasGateMinions(game, gate.PathIndex, enemy) then
            return
        end
        onCleared()
    end)
end

function Entity.HasGateMinions(game: Game, pathIndex: number, ignoredEnemy: Enemy?): boolean
    for _, enemy in game.Enemies do
        if enemy == ignoredEnemy or enemy.Alive == false then
            continue
        end
        if enemy.GetPathIndex and enemy:GetPathIndex() == pathIndex and EnemyHasTag(enemy, "RiftGate") then
            return true
        end
    end
    return false
end

function Entity.ClearPathEntities(game: Game, pathIndex: number)
    local function isOnGatePath(entityPathIndex): boolean
        if entityPathIndex == pathIndex or entityPathIndex == -pathIndex then
            return true
        end
        if entityPathIndex == `REVERSE_{pathIndex}` then
            return true
        end
        return false
    end

    -- safe mutate even if it's slower
    local enemies = {}
    for _, enemy in game.Enemies do
        if enemy.GetPathIndex and isOnGatePath(enemy:GetPathIndex()) then
            table.insert(enemies, enemy)
        end
    end
    for _, enemy in enemies do
        enemy:Destroy()
    end

    local summons = {}
    for _, summon in game.Summons do
        if summon.GetPathIndex and isOnGatePath(summon:GetPathIndex()) then
            table.insert(summons, summon)
        end
    end
    for _, summon in summons do
        summon:Destroy()
    end
end

function Entity.EnemySpawnLoop(game: Game, gate: Gate, onCleared: () -> ())
    -- game.IsActive is gone once the game is destroyed
    local wave = game:GetWave()
    local spawnCount = Constants.EnemySpawnCount
    local spawnInterval = Constants.BatchSpawnDuration / spawnCount
    while gate.Spawning and game.IsActive and game:IsActive() do
        for _ = 1, spawnCount do
            if not gate.Spawning or not game.IsActive or not game:IsActive() then
                return
            end
            local enemy = game:SpawnEnemy({
                Type = gate.EnemyType,
                PathIndex = gate.PathIndex,
                Health = GetScaledEnemyHealth(game, gate.EnemyType, wave, "GateEnemyScaling"),
                Tags = { "RiftGate" }
            })
            if enemy then
                WatchGateMinion(game, gate, enemy, onCleared)
            end
            game.TimeManager:Wait(spawnInterval)
        end
        game.TimeManager:Wait(Constants.BatchSpawnDelay)
    end
end

function Entity.SpawnGateCore(game: Game, gate: Gate, onStopped: () -> ())
    local wave = game:GetWave()
    local health = GetScaledEnemyHealth(game, gate.EnemyType, wave, "GateHealthScaling")
    local enemy = game:SpawnEnemy({
        Type = "RiftGateCore",
        Name = "Gate",
        PathIndex = gate.PathIndex,
        WaypointIndex = 1,
        PathProgress = 0,
        Health = health,
        DefaultSpeed = 0,
        DisabledBaseDamage = true,
        YenDropDisabled = true,
        HealthBarOffset = Constants.HealthBarOffset,
        HealthBarScale = Constants.HealthBarScale,
        HealthBarDistance = Constants.HealthBarDistance
    })
    if not enemy then
        return
    end

    local pinnedCFrame = enemy:GetCFrame()
    if pinnedCFrame then
        enemy:SetForcedCFrame(pinnedCFrame)
    end
    enemy:MakeUntargetable()
    gate.Core = enemy
    enemy.Died:Once(function()
        gate.Core = nil
        onStopped()
    end)
end

function Entity.DestroyGateCore(gate: Gate)
    local core = gate.Core
    gate.Core = nil
    if core and core.Alive and core.Destroy then
        core:Destroy()
    end
end

return Entity
