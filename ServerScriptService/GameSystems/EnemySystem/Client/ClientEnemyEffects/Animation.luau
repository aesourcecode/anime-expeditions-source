local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local EnemyAnimations = Assets:WaitForChild("Animations"):WaitForChild("EnemyAnimations")
local ProvidedAssets = Assets:WaitForChild("ProvidedAssets")

local Utils = require(Shared:WaitForChild("Utils"))

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local animTrack = nil

    replica.OnClientEvent:Connect(function(action: string, animationName)
        if action ~= "pa" then
            return
        end
        if not enemyModel or not enemyModel.Parent then
            return
        end

        if animTrack and animTrack.IsPlaying then
            animTrack:Stop()
        end

        if animationName ~= nil then
            local animation = EnemyAnimations:FindFirstChild(animationName, true)
                or ProvidedAssets:FindFirstChild(animationName, true)
                or enemyModel:FindFirstChild(animationName, true)
            animTrack = Utils:PlayAnimation(enemyModel, animation, Enum.AnimationPriority.Action4)
        end
    end)
end
