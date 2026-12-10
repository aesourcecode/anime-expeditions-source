local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MaidClass = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local ProvidedAssets = Assets:WaitForChild("ProvidedAssets")

local EnemyUtils = require(Shared:WaitForChild("EnemyUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

local function startAttackLoop(enemyModel: Model, replica: ReplicaClient.Replica, maid: MaidClass.Class, isStunned: {})
    local animation = EnemyUtils:GetAnimation(enemyModel, "Attack") or ProvidedAssets:FindFirstChild("AttackAnim", true)
    local prevTrack: AnimationTrack = nil

    maid:Add(task.spawn(function()
        while true do
            local attackRate = replica.Data.AttackRate or 1
            task.wait(attackRate)

            if prevTrack and not prevTrack.IsPlaying then
                prevTrack:Destroy()
                prevTrack = nil
            end

            if isStunned.Value == true then
                continue
            end

            if not prevTrack then
                prevTrack = Utils:PlayAnimation(enemyModel, animation, Enum.AnimationPriority.Action4, false)
            end
        end
    end))
end

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local maid = MaidClass.new()
    local isStunned = { Value = EnemyUtils:IsStunned(replica.Data) }

    replica:OnSet({ "Attacking" }, function(newValue)
        maid:Destroy()
        if not newValue then
            return
        end
        startAttackLoop(enemyModel, replica, maid, isStunned)
    end)

    replica:OnChange(function(_, path: { any }, value)
        if not enemyModel or not enemyModel.Parent then
            return
        end
        if path[1] ~= "StatusEffects" and path[1] ~= "Immobilized" then
            return
        end

        isStunned.Value = EnemyUtils:IsStunned(replica.Data)
    end)

    replica.Maid:Add(maid)
end
