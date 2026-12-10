local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")

local Utils = require(Shared:WaitForChild("Utils"))

local function spawnEffect(enemyModel, isSummon: boolean)
    local spawnVFX = VisualEffects.EnemyEffects
    local effect = isSummon and spawnVFX.SummonSpawn.summon or spawnVFX.EnemySpawn.enemy
    effect = effect:Clone()

    effect.Parent = enemyModel.PrimaryPart
    Utils:Emit(effect)
    game.Debris:AddItem(effect, 1)
end

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    if tick() - params.LastVfxTime < params.VfxCD then
        return
    end

    spawnEffect(enemyModel, params.IsSummon)
end
