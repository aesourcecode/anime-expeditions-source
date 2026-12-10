local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")

local Utils = require(Shared:WaitForChild("Utils"))

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    replica:OnSet({ "Exploded" }, function()
        if not enemyModel or not enemyModel.Parent then
            return
        end
        Utils:CastVFX(VisualEffects.EnemyEffects.Explosion, enemyModel.PrimaryPart.CFrame, 3)
    end)
end
