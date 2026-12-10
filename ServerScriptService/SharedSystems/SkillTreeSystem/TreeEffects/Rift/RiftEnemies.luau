--[[

RiftEnemies

Spawning extra enemies for the Rift nodes (goblins, stored enemies). They walk the main
path like a wave enemy but don't count toward clearing the wave.

--]]

const ReplicatedStorage = game:GetService("ReplicatedStorage")

const Enemies = require("@game/ReplicatedStorage/Shared/Information/Enemies")
const t = require("@packages/t")

export type SpawnInfo = {
    Type: string,
    Health: number,
    Name: string?,
    ModelName: string?,
    Speed: number?,
    Scale: number?, -- times the normal size
    DisabledBaseDamage: boolean?
}

const SPAWN_CHECK = t.interface({
    Type = t.string,
    Health = t.numberMin(1),
    Name = t.optional(t.string),
    ModelName = t.optional(t.string),
    Speed = t.optional(t.number),
    Scale = t.optional(t.number),
    DisabledBaseDamage = t.optional(t.boolean)
})

-- Weak so dead enemies don't stick around
const fromTree: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any

const RiftEnemies = {}

-- True for enemies the Rift nodes spawned, so they never get stored or respawned again
function RiftEnemies.isFromTree(enemy: any): boolean
    return fromTree[enemy] == true
end

-- "Basic", "Elite" or "Boss"
function RiftEnemies.getKind(enemyType: string): string
    return Enemies:GetEnemyTypeKey(enemyType)
end

-- The map's first enemy type of this kind by name, skipping hidden ones like gate cores
function RiftEnemies.findType(gameClass: any, kind: string): string?
    const found = {}
    for enemyType, info in gameClass:GetEnemyTypes() do
        if type(info) == "table" and info.Hidden then
            continue
        end
        if RiftEnemies.getKind(enemyType) == kind then
            table.insert(found, enemyType)
        end
    end
    table.sort(found)
    return found[1]
end

-- What a normal enemy of this type has on this wave
function RiftEnemies.getWaveHealth(gameClass: any, enemyType: string, wave: number): number
    return gameClass:GetEnemyHealth({ Type = enemyType }, wave) * gameClass:GetHealthScaling(wave)
end

function RiftEnemies.getDefaultSpeed(enemyType: string): number
    return Enemies:GetDefaultEnemySpeed(RiftEnemies.getKind(enemyType))
end

-- The size the client would build this enemy at (same order as EnemyUtils:GetModelScale).
-- nil if the model can't be resized
function RiftEnemies.getBaseScale(gameClass: any, enemyType: string, modelName: string?): number?
    const model =
        ReplicatedStorage.Assets.Enemies:FindFirstChild(modelName or gameClass:GetModelNameFromType(enemyType))
    if model and model:HasTag("StaticScale") then
        return nil
    end
    return (model and model:GetAttribute("Scale"))
        or Enemies:GetEnemyScale(RiftEnemies.getKind(enemyType))
        or (model and model:IsA("Model") and model:GetScale())
        or 1
end

-- Makes a spawned enemy bigger, does nothing for models that can't be resized
function RiftEnemies.grow(enemy: any, multiplier: number)
    const data = enemy.Replica.Data
    const scale = data.Scale or RiftEnemies.getBaseScale(enemy.GameClass, data.Type, data.ModelName)
    if scale then
        enemy:SetScale(scale * multiplier)
    end
end

-- nil if the game isn't running. Scale is a multiplier on the normal size
function RiftEnemies.spawn(gameClass: any, info: SpawnInfo): any?
    assert(SPAWN_CHECK(info))
    if not gameClass:IsActive() then
        return nil
    end

    const baseScale = if info.Scale then RiftEnemies.getBaseScale(gameClass, info.Type, info.ModelName) else nil
    const typeInfo = gameClass:GetEnemyInfoFromType(info.Type) or {}
    const enemy = gameClass:SpawnEnemy(gameClass:ModifyEnemySpawnInfo({
        Type = info.Type,
        Health = info.Health,
        Name = info.Name,
        ModelName = info.ModelName,
        Speed = info.Speed,
        Scale = if baseScale then baseScale * (info.Scale :: number) else nil,
        DisabledBaseDamage = info.DisabledBaseDamage,
        Modifiers = gameClass:GetEnemyModifiers({}),
        Mechanics = typeInfo.Mechanics,
        Tags = {},
        PathIndex = 1
    }))
    if enemy then
        fromTree[enemy] = true
    end
    return enemy
end

return table.freeze(RiftEnemies)
