local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local EnemyAnimations = Assets:WaitForChild("Animations"):WaitForChild("EnemyAnimations")

local EnemyUtils = require(Shared:WaitForChild("EnemyUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

local HIT_ANIMATION_CD = 0.5
local MAX_HIT_DISTANCE = 60

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local lastHitTime = tick()

    replica:OnSet({ "Health" }, function()
        if not enemyModel or not enemyModel.Parent then
            return
        end
        if tick() - lastHitTime >= HIT_ANIMATION_CD then
            -- Only enemies on screen near the camera react; nobody sees the others.
            local camera = workspace.CurrentCamera
            local position = enemyModel:GetPivot().Position
            if (position - camera.CFrame.Position).Magnitude > MAX_HIT_DISTANCE then
                return
            end
            local _, onScreen = camera:WorldToViewportPoint(position)
            if not onScreen then
                return
            end

            local animNum = tostring(math.random(1, #EnemyAnimations.HitReaction:GetChildren()))

            local fallbackAnim = EnemyAnimations.HitReaction:FindFirstChild(animNum)
            local hitAnimation = EnemyUtils:GetAnimation(enemyModel, "Hit")
            Utils:PlayAnimation(enemyModel, hitAnimation or fallbackAnim, Enum.AnimationPriority.Action, false)
            lastHitTime = tick()
        end
    end)
end
