local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Nodes = require(ReplicatedStorage.Nodes)
local EnemyTargetBounds = require(ReplicatedStorage.Shared.EnemyTargetBounds)
local Information = require(ReplicatedStorage.Shared.Information)

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local EnemyMechanicDirectory = script.Parent.EnemyClass.Mechanics.Special

local REGEN_INTERVAL = 1
local LAST_REGEN_TIME = tick() + REGEN_INTERVAL

Nodes.SPAWN_ENEMY:IgnoreClient()
Nodes.SPAWN_ENEMY:Connect(function(enemyInfo: EnemyClass.EnemyInfo?)
    local newEnemy = EnemyClass.new(enemyInfo)
    return newEnemy
end)

Nodes.GET_ENEMY_BY_ID:IgnoreClient()
Nodes.GET_ENEMY_BY_ID:Connect(function(enemyId: string)
    return EnemyClass.Get(enemyId)
end)

Nodes.GET_ENEMY_INFO:IgnoreClient()
Nodes.GET_ENEMY_INFO:Connect(function(enemyId: string)
    local enemy = EnemyClass.Get(enemyId)
    return enemy.Replica.Data
end)

Nodes.GET_ENEMY_INFOS:Connect(function(enemyIds: { string })
    local result = {}

    for _, enemyId in enemyIds do
        local enemy = EnemyClass.Get(enemyId)

        if not enemy then
            continue
        end
        result[enemyId] = enemy.Replica.Data
    end

    return result
end)
Nodes.GET_ENEMY_INFOS:IgnoreClient()

Nodes.GET_ACTIVE_ENEMIES:IgnoreClient()
Nodes.GET_ACTIVE_ENEMIES:Connect(function()
    return EnemyClass.GetAll()
end)

Nodes.GET_ENEMY_CFRAME:IgnoreClient()
Nodes.GET_ENEMY_CFRAME:Connect(function(enemyId: string)
    local enemy = EnemyClass.Get(enemyId)
    return enemy and enemy:GetCFrame()
end)

Nodes.GET_ENEMY_POSITION:IgnoreClient()
Nodes.GET_ENEMY_POSITION:Connect(function(enemyId: string)
    local enemy = EnemyClass.Get(enemyId)
    return enemy and enemy:GetCFrame().Position
end)

Nodes.GET_CURRENT_ENEMY_PROGRESS:Connect(function(enemyId)
    local class = EnemyClass.Get(enemyId)
    return class and class.PathProgress
end)

Nodes.GET_ALL_ENEMIES:IgnoreClient()
Nodes.GET_ALL_ENEMIES:Connect(function(gameId: string?, mapId: string?)
    return EnemyClass.GetAll(gameId, mapId)
end)

Nodes.GET_STRONGEST_ENEMY:IgnoreClient()
Nodes.GET_STRONGEST_ENEMY:Connect(function(gameId: string?, mapId: string?)
    local allEnemies = EnemyClass.GetAll(gameId, mapId)
    local strongest = nil
    local highestHP = 0

    for _, enemy: EnemyClass.Class in allEnemies do
        local health = enemy:GetHealth()
        if health > highestHP then
            strongest = enemy
            highestHP = health
        end
    end

    return strongest
end)

Nodes.GET_ENEMY_CFRAMES:IgnoreClient()
Nodes.GET_ENEMY_CFRAMES:Connect(function(params: {})
    local toReturn = {}
    local targetBounds

    for _, enemy in EnemyClass.GetAll(params.GameID, params.MapID) do
        if enemy:IsUntargetable() then
            continue
        end
        local enemyId = tostring(enemy.Replica.Id)
        local cframe = enemy:GetCFrame()
        local data = enemy.Replica.Data
        toReturn[enemyId] = cframe
        if data.TargetBounds then
            local bounds = EnemyTargetBounds.FromReplica(data, cframe)
            if bounds then
                targetBounds = targetBounds or {}
                targetBounds[enemyId] = bounds
            end
        end
    end

    return toReturn, targetBounds
end)

local function getEnemyMechanicList(player: Player?): { string }
    if player and not Information:HasCommandAccess(player) then
        return
    end

    local modules = EnemyMechanicDirectory:GetChildren()
    local output = {}

    for _, module in modules do
        table.insert(output, module.Name)
    end
    table.sort(output)
    return output
end
Nodes.GET_ENEMY_MECHANIC_LIST:HandleRequest(getEnemyMechanicList)
Nodes.GET_ENEMY_MECHANIC_LIST:IgnoreClient(getEnemyMechanicList)
Nodes.GET_ENEMY_MECHANIC_LIST:Connect(getEnemyMechanicList)
