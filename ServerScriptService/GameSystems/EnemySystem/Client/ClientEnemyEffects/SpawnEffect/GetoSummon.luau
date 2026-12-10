local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local ProvidedAssets = Assets:WaitForChild("ProvidedAssets")
local ExpeditionEnemyVFX = ProvidedAssets:WaitForChild("Expeditions"):WaitForChild("EnemyEffects")

local Utils = require(Shared:WaitForChild("Utils"))

local function spawnEffect(enemyModel, isSummon: boolean)
    if not enemyModel or not enemyModel.PrimaryPart then
        return
    end

    local spawnVFX = ExpeditionEnemyVFX.GetoSummon
    local effect = spawnVFX:Clone()
    effect:PivotTo(enemyModel.PrimaryPart.CFrame)
    effect.Parent = enemyModel.PrimaryPart
    Utils:Emit(effect)
    game.Debris:AddItem(effect, 1)
end

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    spawnEffect(enemyModel)
end
