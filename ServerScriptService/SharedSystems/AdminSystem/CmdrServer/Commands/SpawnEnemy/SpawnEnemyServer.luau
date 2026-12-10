local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, enemyType: string, health: number?, enemyMechanicList: { string }?)
    local player = context.Executor
    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if currentGame then
        local enemyMechanicList = enemyMechanicList or {}
        local enemyMechanics = {}

        for _, mechanic in enemyMechanicList do
            enemyMechanics[mechanic] = {}
        end

        currentGame:SpawnEnemy({
            MaxHealth = health,
            Health = health,
            Type = enemyType,
            Mechanics = enemyMechanics
        }, player)
        return "Enemy spawned successfully"
    end
    return "success"
end
