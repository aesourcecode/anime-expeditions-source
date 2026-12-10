local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local TimeManager = require(Shared:WaitForChild("TimeManager"))

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local EnemyEffects = VisualEffects:WaitForChild("EnemyEffects")

local EffectLifetime = 5

local function getAsset(assetName: string): Instance?
    local folder = EnemyEffects:FindFirstChild("WetGrenadier")
    if not folder then
        warn("wetGrenadier VFX folder is missing")
        return nil
    end
    local asset = folder:FindFirstChild(assetName)
    if not asset then
        warn("wetGrenadier VFX asset is missing:", assetName)
        return nil
    end
    return asset
end

local function emitAt(asset: Instance, emitCFrame: CFrame)
    local timeManager = TimeManager.new(1)
    local clone = asset:Clone()
    clone.Parent = workspace.CurrentCamera
    if clone:IsA("Model") or clone:IsA("BasePart") then
        clone:PivotTo(emitCFrame)
    elseif clone:IsA("BasePart") then
        clone.CFrame = emitCFrame
    end

    timeManager:GetParticles():AbsoluteEmit(clone)
    Debris:AddItem(clone, EffectLifetime)
    task.delay(EffectLifetime, function()
        timeManager:Destroy()
    end)
end

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    if not Nodes.GET_SETTING_VALUE:InvokeSelf("DisplayEnemyEffects") then
        return
    end
    if not enemyModel or not enemyModel.Parent then
        return
    end
    local deathExplosion = getAsset("DeathExplosion")
    if not deathExplosion then
        return
    end
    emitAt(deathExplosion, enemyModel:GetPivot())
end
