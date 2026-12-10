local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Assets = ReplicatedStorage:WaitForChild("Assets")

local VisualEffects = Assets:WaitForChild("VisualEffects")
local EnemyVFX = VisualEffects:WaitForChild("EnemyEffects")
local EnemyAnimations = Assets:WaitForChild("Animations"):WaitForChild("EnemyAnimations")
local Utils = require(Shared:WaitForChild("Utils"))

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    local thread = task.defer(function()
        local duration = params.Duration or 2

        local emitCFrame = enemyModel:GetPivot() * CFrame.new(0, -1, 0)
        local toggleVfxCFrame = (enemyModel:GetPivot() * CFrame.new(0, -5, 0)) * CFrame.Angles(math.rad(-90), 0, 0)

        local toggleVFX = Utils:SpawnVFX(EnemyVFX["Enable Burrow"], toggleVfxCFrame, 5)
        replica.Maid:Add(toggleVFX)
        Utils:Toggle(toggleVFX, false)

        local burrow = Utils:CastVFX(EnemyVFX["Emit Burrow"], emitCFrame)
        replica.Maid:Add(burrow)

        local animationTrack =
            Utils:PlayAnimation(enemyModel, EnemyAnimations.Takedown, Enum.AnimationPriority.Action4, false)
        animationTrack:AdjustSpeed(1.5)
        Utils:Toggle(toggleVFX, true)

        local list = {}
        for i, v in enemyModel:GetDescendants() do
            if (v:IsA("BasePart") or v:IsA("Decal")) and v.Transparency == 0 then
                TweenService:Create(v, TweenInfo.new(0.3), { Transparency = 1 }):Play()
                table.insert(list, v)
            end
        end

        task.wait(duration / 2)
        animationTrack:Stop()

        local animationTrack =
            Utils:PlayAnimation(enemyModel, EnemyAnimations.Takedown, Enum.AnimationPriority.Action4, false)
        animationTrack.TimePosition = 1.5
        animationTrack:AdjustSpeed(-1.5)

        task.wait(duration / 2)
        local burrow = Utils:CastVFX(EnemyVFX["Emit Burrow"], emitCFrame)
        replica.Maid:Add(burrow)
        Utils:Toggle(toggleVFX, false)

        for i, v in list do
            TweenService:Create(v, TweenInfo.new(0.3), { Transparency = 0 }):Play()
        end
    end)

    replica.Maid:Add(function()
        pcall(task.cancel, thread)
        thread = nil
    end)
end
