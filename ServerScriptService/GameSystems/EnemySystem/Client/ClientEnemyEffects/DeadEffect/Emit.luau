local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DestroyQueue = require(script.Parent.DestroyQueue)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")

local Utils = require(Shared:WaitForChild("Utils"))

local function spawnEffect(enemyModel: Model, isSummon: boolean)
    local spawnVFX = VisualEffects.EnemyEffects
    local effect = spawnVFX.Teleport:Clone()
    effect.Anchored = true
    effect.CanCollide = false
    effect.CanQuery = false
    effect.Massless = false
    effect.CanTouch = false
    effect.Parent = game.Workspace.CurrentCamera

    effect:PivotTo(enemyModel.PrimaryPart and enemyModel.PrimaryPart.CFrame or CFrame.identity)
    Utils:Emit(effect)
    game.Debris:AddItem(effect, 1)
    DestroyQueue.Queue(enemyModel)
end

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    if tick() - params.LastVfxTime < params.VfxCD then
        return
    end
    spawnEffect(enemyModel, params.IsSummon)
end
