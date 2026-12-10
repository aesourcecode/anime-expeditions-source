local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Utils = require(Shared:WaitForChild("Utils"))

local StatusEffect = {}
local Maids = {}

function StatusEffect.Add(model: Model, replica: ReplicaClient.Replica)
    if not Maids[model] then
        Maids[model] = Maid.new()
    end

    local animator = Utils:FindAnimator(model)
    local animations = animator:GetPlayingAnimationTracks()

    local resetList = {}
    for _, animation: AnimationTrack in animations do
        local oldSpeed = animation.Speed
        animation:AdjustSpeed(0)
        resetList[animation] = oldSpeed
    end

    Maids[model]:Add(function()
        for animation, oldSpeed in resetList do
            animation:AdjustSpeed(oldSpeed)
        end
    end)
end

function StatusEffect.Remove(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        Maids[model]:Destroy()
        Maids[model] = nil
    end
end

return StatusEffect
