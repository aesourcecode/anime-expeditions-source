local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")

local Utils = require(Shared:WaitForChild("Utils"))
local COOLDOWN = 0.1

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local oldValue = replica.Data.Shield
    local lastHit = os.clock()

    replica:OnSet({ "Shield" }, function()
        if not enemyModel or not enemyModel.Parent then
            return
        end
        local newValue = replica.Data.Shield

        if newValue < oldValue then
            if os.clock() - lastHit < COOLDOWN then
                return
            end
            local cframe = enemyModel.PrimaryPart.CFrame
            Utils:CastVFX(VisualEffects.EnemyEffects.ShieldBreak, cframe)
        end

        oldValue = newValue
        lastHit = os.clock()
    end)
end
