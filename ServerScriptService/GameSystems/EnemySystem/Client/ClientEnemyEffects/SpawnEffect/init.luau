local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local SPAWN_VFX_CD = 1 / 10
local LAST_VFX_TIME = tick() + SPAWN_VFX_CD

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    local spawnEffect = replica.Data.SpawnEffect or "Default"
    local effectModule = script:FindFirstChild(spawnEffect)

    if not effectModule then
        effectModule = script.default
        warn(`Spawn effect {spawnEffect} not found!`)
    end

    effectModule = require(effectModule)
    effectModule(enemyModel, replica, {
        LastVfxTime = LAST_VFX_TIME,
        VfxCD = SPAWN_VFX_CD,
        IsSummon = params.IsSummon
    })
    LAST_VFX_TIME = tick()
end
