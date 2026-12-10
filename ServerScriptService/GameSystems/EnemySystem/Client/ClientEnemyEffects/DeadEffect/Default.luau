local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DestroyQueue = require(script.Parent.DestroyQueue)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local EnemyUtils = require(Shared:WaitForChild("EnemyUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

local ANIMATION_SPEED = 1.1
local DEAD_EFFECT_MOVING_TWEEN_INFO =
    TweenInfo.new(2 / ANIMATION_SPEED, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local _DEAD_EFFECT_FADEOUT_TWEEN_INFO = TweenInfo.new(2 / ANIMATION_SPEED, Enum.EasingStyle.Linear)

local function deadEffect(enemyModel)
    Utils:StopAllAnimations(enemyModel)

    local takedownAnim = EnemyUtils:GetAnimation(enemyModel, "Takedown")
    local animationTrack = Utils:PlayAnimation(enemyModel, takedownAnim, Enum.AnimationPriority.Action4, false)
    animationTrack:AdjustSpeed(1.2 * ANIMATION_SPEED)

    for _, object: ParticleEmitter in enemyModel:GetDescendants() do
        if object:IsA("ParticleEmitter") then
            object.Enabled = false
        end
    end

    task.wait(1 / ANIMATION_SPEED)

    local animationEnded
    animationEnded = animationTrack.Ended:Once(function()
        animationTrack.TimePosition = animationTrack.Length
        animationTrack:AdjustSpeed(0)
    end)

    TweenService:Create(enemyModel.PrimaryPart, DEAD_EFFECT_MOVING_TWEEN_INFO, {
        CFrame = enemyModel.PrimaryPart.CFrame - Vector3.new(0, 2, 0)
    }):Play()
    task.wait(DEAD_EFFECT_MOVING_TWEEN_INFO.Time)

    if animationEnded.Connected then
        animationEnded:Disconnect()
    end
end

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data

    if replicaData.Finished then
        DestroyQueue.Queue(enemyModel)
    else
        deadEffect(enemyModel)
        DestroyQueue.Queue(enemyModel)
    end
end
