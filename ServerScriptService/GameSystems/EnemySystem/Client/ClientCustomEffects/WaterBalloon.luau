local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local TimeManager = require(Shared:WaitForChild("TimeManager"))
local Utils = require(Shared:WaitForChild("Utils"))

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local EnemyEffects = VisualEffects:WaitForChild("EnemyEffects")
local ArcProjectile = require(script.Parent:WaitForChild("Modules"):WaitForChild("ArcProjectile"))
local EnemyAnimations = Assets:WaitForChild("Animations"):WaitForChild("EnemyAnimations")
local TagInfo = require(Shared.Information).EnemyModifiers.List.WetGrenadier
local EffectLifetime = 5

local BalloonDuration = 0.8
local BalloonHeight = 8
type Params = { UnitId: number, TargetType: "Unit" | "Enemy" }
local function getAsset(assetName: string): Instance?
    local folder = EnemyEffects:FindFirstChild("WetGrenadier")
    if not folder then
        warn("WetGrenadier VFX folder is missing")
        return nil
    end
    local asset = folder:FindFirstChild(assetName)
    if not asset then
        warn("WetGrenadier VFX asset is missing:", assetName)
        return nil
    end
    return asset
end

local function getTargetModel(params: Params): Model?
    if params.TargetType == "Unit" then
        local unitId = params.UnitId or params.TargetId
        return Nodes.GET_UNIT_MODEL_FROM_ID:InvokeSelf(tostring(unitId))
    end
    return Nodes.GET_ENEMY_MODEL:InvokeSelf(params.TargetId)
end

local function splashAt(asset: Instance, cframe: CFrame)
    Utils:CastVFX(asset, cframe, 3)
end

local function emitAt(asset: Instance, emitCFrame: CFrame)
    local timeManager = TimeManager.new(1)
    local clone = asset:Clone() :: BasePart
    clone.Parent = workspace.CurrentCamera
    clone.CFrame = emitCFrame

    timeManager:GetParticles():AbsoluteEmit(clone)
    task.delay(EffectLifetime, function()
        if clone and clone.Parent then
            clone:Destroy()
        end
        timeManager:Destroy()
    end)
end

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: Params)
    if not Nodes.GET_SETTING_VALUE:InvokeSelf("DisplayEnemyEffects") then
        warn("enemy effects are disabled")
        return
    end

    local targetModel = getTargetModel(params)
    if not targetModel or not targetModel.Parent then
        warn("no target model")
        return
    end

    -- will need animations..
    local splashName = if params.TargetType == "Unit" then "StunSplash" else "Splash"
    local splash = getAsset(splashName)
    if not splash then
        warn("no splash asset")
        return
    end
    local finishPosition = targetModel:GetPivot().Position
    local landCFrame = CFrame.new(finishPosition)

    local balloonAsset = getAsset("WaterBalloon") -- splash at target if no balloon just in case
    if not balloonAsset then
        splashAt(splash, landCFrame)
        warn("no balloon asset")
        return
    end
    local timeManager = TimeManager.new(1)
    local balloon = balloonAsset:Clone()
    replica.Maid:Add(balloon)

    local animation = EnemyAnimations:WaitForChild("WaterBalloonThrow")
    local track = Utils:PlayAnimation(enemyModel, animation, Enum.AnimationPriority.Action, false)
    if track then
        replica.Maid:Add(track)
    end

    task.delay(TagInfo.ThrowReleaseTime, function()
        if not enemyModel or not enemyModel.Parent then
            return
        end
        local throwPart = enemyModel:FindFirstChild("Right Arm")
        local throwCFrame = throwPart.CFrame * CFrame.new(0, throwPart.Size.Z / 2, 0)
        local heartbeat = ArcProjectile.Fire({
            Projectile = balloon,
            Start = throwCFrame.Position,
            Finish = finishPosition,
            Duration = BalloonDuration,
            Height = BalloonHeight,
            TimeManager = timeManager,
            OnLand = function()
                splashAt(splash, landCFrame)
                timeManager:Destroy()
                balloon:Destroy()
            end
        })
        replica.Maid:Add(heartbeat)
    end)

    replica.Maid:Add(timeManager)
end
