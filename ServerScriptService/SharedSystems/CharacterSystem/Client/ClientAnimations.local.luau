local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Utils = require(Shared:WaitForChild("Utils"))
local Nodes = require(ReplicatedStorage.Nodes)
local ActiveAnimations = {}

local function stopAnimation(model: Model, animationId: string)
    if ActiveAnimations[model][animationId] then
        ActiveAnimations[model][animationId]:Stop()
        ActiveAnimations[model][animationId] = nil
    end
end

local function playAnimation(model: Model, animationId: string, priority: Enum.AnimationPriority?, looped: boolean?)
    print("model", model, " animationid", animationId)
    if not ActiveAnimations[model] then
        ActiveAnimations[model] = {}
        model.Destroying:Once(function()
            table.clear(ActiveAnimations[model])
        end)
    end

    if ActiveAnimations[model][animationId] then
        stopAnimation(model)
    end

    ActiveAnimations[model][animationId] = Utils:PlayAnimation(model, animationId, priority, looped)
end

Nodes.START_PLAYER_ANIMATION:Connect(playAnimation)
Nodes.STOP_PLAYER_ANIMATION:Connect(stopAnimation)
