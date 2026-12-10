local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Utils = require(Shared:WaitForChild("Utils"))

local Assets = ReplicatedStorage:WaitForChild("Assets")
local EnemyAnimations = Assets:WaitForChild("Animations"):WaitForChild("EnemyAnimations")

local StatusEffect = {}
local Maids = {}

function StatusEffect.Add(model: Model, replica: ReplicaClient.Replica)
    if not Maids[model] then
        Maids[model] = Maid.new()
    end

    local connection = replica:OnSet({ "Speed" }, function(newSpeed)
        if newSpeed <= 0 and not Maids[model].Track then
            Maids[model].Track = Utils:PlayAnimation(model, EnemyAnimations.Stun, Enum.AnimationPriority.Action4, true)
        elseif Maids[model].Track then
            Maids[model].Track = nil
        end
    end)

    Maids[model]:Add(connection)
end

function StatusEffect.Remove(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        Maids[model]:Destroy()
        Maids[model] = nil
    end
end

return StatusEffect
